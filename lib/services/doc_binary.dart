import 'dart:typed_data';

/// Minimal reader for legacy Word 97-2003 (.doc) files.
///
/// A .doc is an OLE compound file. The text is located through the "piece table"
/// stored in the 0Table or 1Table stream. Throws [FormatException] when the file
/// is damaged or encrypted.
String extractDocText(Uint8List bytes) {
  try {
    return _extract(bytes);
  } on RangeError {
    throw const FormatException('Damaged .doc file');
  }
}

const _end = 0xFFFFFFFA;

class _Entry {
  _Entry(this.start, this.size);
  final int start, size;
}

String _extract(Uint8List b) {
  final data = ByteData.sublistView(b);
  if (b.length < 512 || data.getUint32(0, Endian.little) != 0xE011CFD0) {
    throw const FormatException('Not a Word document');
  }
  final ss = 1 << data.getUint16(0x1E, Endian.little);
  if (ss != 512 && ss != 4096) throw const FormatException('Bad sector size');

  Uint8List sector(int n) => Uint8List.sublistView(b, (n + 1) * ss, ((n + 2) * ss).clamp(0, b.length));
  List<int> words(Uint8List s) {
    final d = ByteData.sublistView(s);
    return [for (var i = 0; i + 4 <= s.length; i += 4) d.getUint32(i, Endian.little)];
  }

  // DIFAT, then FAT.
  final difat = <int>[for (var i = 0; i < 109; i++) data.getUint32(0x4C + i * 4, Endian.little)];
  var next = data.getUint32(0x44, Endian.little);
  var guard = 0;
  while (next < _end && guard++ < 1000) {
    final w = words(sector(next));
    difat.addAll(w.sublist(0, w.length - 1));
    next = w.last;
  }
  final fat = <int>[];
  for (final s in difat) {
    if (s < _end) fat.addAll(words(sector(s)));
  }

  Uint8List chain(int start, [int? size]) {
    final out = BytesBuilder(copy: false);
    var s = start;
    var steps = 0;
    while (s < _end && s < fat.length && steps++ <= fat.length) {
      out.add(sector(s));
      s = fat[s];
    }
    final all = out.takeBytes();
    return size == null || size >= all.length ? all : Uint8List.sublistView(all, 0, size);
  }

  // Directory.
  final dir = chain(data.getUint32(0x30, Endian.little));
  final dd = ByteData.sublistView(dir);
  final entries = <String, _Entry>{};
  for (var o = 0; o + 128 <= dir.length; o += 128) {
    final len = dd.getUint16(o + 64, Endian.little);
    if (len < 2 || len > 64) continue;
    final name = String.fromCharCodes([for (var i = 0; i < len - 2; i += 2) dd.getUint16(o + i, Endian.little)]);
    entries[name] = _Entry(dd.getUint32(o + 116, Endian.little), dd.getUint32(o + 120, Endian.little));
  }

  final root = entries['Root Entry'];
  if (root == null) throw const FormatException('No root entry');
  final cutoff = data.getUint32(0x38, Endian.little);
  final miniStream = chain(root.start, root.size);
  final miniFat = words(chain(data.getUint32(0x3C, Endian.little)));

  Uint8List stream(String name) {
    final e = entries[name];
    if (e == null) throw FormatException('Missing stream $name');
    if (e.size >= cutoff) return chain(e.start, e.size);
    final out = BytesBuilder(copy: false);
    var s = e.start;
    var steps = 0;
    while (s < _end && steps++ <= miniFat.length) {
      out.add(Uint8List.sublistView(miniStream, s * 64, s * 64 + 64));
      s = miniFat[s];
    }
    final all = out.takeBytes();
    return Uint8List.sublistView(all, 0, e.size.clamp(0, all.length));
  }

  final word = stream('WordDocument');
  final wd = ByteData.sublistView(word);
  final flags = wd.getUint16(0x0A, Endian.little);
  if (flags & 0x0100 != 0) throw const FormatException('Password protected');
  final table = stream(flags & 0x0200 != 0 ? '1Table' : '0Table');
  final fcClx = wd.getUint32(0x1A2, Endian.little);
  final lcbClx = wd.getUint32(0x1A6, Endian.little);
  final mainLength = wd.getUint32(0x4C, Endian.little);

  final clx = Uint8List.sublistView(table, fcClx, fcClx + lcbClx);
  final cd = ByteData.sublistView(clx);
  var p = 0;
  while (clx[p] == 1) {
    p += 3 + cd.getUint16(p + 1, Endian.little);
  }
  if (clx[p] != 2) throw const FormatException('No piece table');
  final length = cd.getUint32(p + 1, Endian.little);
  final plc = p + 5;
  final n = (length - 4) ~/ 12;

  final codes = <int>[];
  for (var i = 0; i < n && codes.length < mainLength; i++) {
    final from = cd.getUint32(plc + i * 4, Endian.little);
    final to = cd.getUint32(plc + (i + 1) * 4, Endian.little);
    final fc = cd.getUint32(plc + (n + 1) * 4 + i * 8 + 2, Endian.little);
    final count = to - from;
    if (fc & 0x40000000 != 0) {
      final offset = (fc & 0x3FFFFFFF) ~/ 2;
      for (var k = 0; k < count; k++) {
        codes.add(_cp1252(word[offset + k]));
      }
    } else {
      for (var k = 0; k < count; k++) {
        codes.add(wd.getUint16(fc + k * 2, Endian.little));
      }
    }
  }
  return _clean(codes.length > mainLength ? codes.sublist(0, mainLength) : codes);
}

/// Turns Word control characters into plain text and drops field instructions.
String _clean(List<int> codes) {
  final out = <int>[];
  final fields = <bool>[]; // true while inside the instruction part
  for (final c in codes) {
    if (c == 0x13) {
      fields.add(true);
    } else if (c == 0x14) {
      if (fields.isNotEmpty) fields[fields.length - 1] = false;
    } else if (c == 0x15) {
      if (fields.isNotEmpty) fields.removeLast();
    } else if (fields.contains(true)) {
      continue;
    } else if (c == 0x0D || c == 0x0B || c == 0x0C) {
      out.add(0x0A);
    } else if (c == 0x07) {
      out.add(0x09);
    } else if (c == 0x09 || c == 0x0A || c >= 0x20) {
      out.add(c);
    }
  }
  return String.fromCharCodes(out);
}

const _cp1252Map = {
  0x80: 0x20AC, 0x82: 0x201A, 0x83: 0x0192, 0x84: 0x201E, 0x85: 0x2026, 0x86: 0x2020, 0x87: 0x2021,
  0x88: 0x02C6, 0x89: 0x2030, 0x8A: 0x0160, 0x8B: 0x2039, 0x8C: 0x0152, 0x8E: 0x017D, 0x91: 0x2018,
  0x92: 0x2019, 0x93: 0x201C, 0x94: 0x201D, 0x95: 0x2022, 0x96: 0x2013, 0x97: 0x2014, 0x98: 0x02DC,
  0x99: 0x2122, 0x9A: 0x0161, 0x9B: 0x203A, 0x9C: 0x0153, 0x9E: 0x017E, 0x9F: 0x0178,
};

int _cp1252(int byte) => _cp1252Map[byte] ?? byte;
