import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:xml/xml.dart';

import '../validation.dart';
import 'doc_binary.dart';
import 'errors.dart';

class Extraction {
  const Extraction.ok(this.text) : error = null;
  const Extraction.fail(this.error) : text = '';
  final String text;
  final GenError? error;
}

/// Top level so it can run in a background isolate with `compute`.
Extraction extractText((String, Uint8List) input) {
  final (name, bytes) = input;
  try {
    final raw = switch (extensionOf(name)) {
      'pdf' => _pdf(bytes),
      'docx' => _docx(bytes),
      'pptx' => _pptx(bytes),
      'doc' => extractDocText(bytes),
      'txt' => _txt(bytes),
      _ => throw const FormatException('Unsupported'),
    };
    final text = raw.replaceAll(RegExp(r'[ \t]+'), ' ').replaceAll(RegExp(r'\n\s*\n+'), '\n').trim();
    if (text.length < minTextLength) return const Extraction.fail(GenError.noText);
    return Extraction.ok(text.length > maxTextLength ? text.substring(0, maxTextLength) : text);
  } catch (_) {
    return const Extraction.fail(GenError.damaged);
  }
}

String _pdf(Uint8List bytes) {
  final document = PdfDocument(inputBytes: bytes);
  try {
    return PdfTextExtractor(document).extractText();
  } finally {
    document.dispose();
  }
}

String _txt(Uint8List b) {
  if (b.length >= 2 && ((b[0] == 0xFF && b[1] == 0xFE) || (b[0] == 0xFE && b[1] == 0xFF))) {
    final little = b[0] == 0xFF;
    return String.fromCharCodes([
      for (var i = 2; i + 1 < b.length; i += 2) little ? b[i] | (b[i + 1] << 8) : (b[i] << 8) | b[i + 1],
    ]);
  }
  final s = utf8.decode(b, allowMalformed: true);
  return s.startsWith('\uFEFF') ? s.substring(1) : s;
}

XmlDocument _xml(ArchiveFile f) => XmlDocument.parse(utf8.decode(f.content as List<int>));

/// Joins the text runs of every paragraph. [p] and [t] are qualified tag names.
String _paragraphs(XmlDocument doc, String p, String t) {
  final out = StringBuffer();
  for (final paragraph in doc.findAllElements(p)) {
    for (final e in paragraph.descendantElements) {
      final tag = e.name.qualified;
      if (tag == t) out.write(e.innerText);
      if (tag == 'w:tab') out.write(' ');
      if (tag == 'w:br' || tag == 'a:br') out.write('\n');
    }
    out.write('\n');
  }
  return out.toString();
}

String _docx(Uint8List bytes) {
  final zip = ZipDecoder().decodeBytes(bytes);
  final main = zip.findFile('word/document.xml');
  if (main == null) throw const FormatException('Not a Word document');
  return _paragraphs(_xml(main), 'w:p', 'w:t');
}

String _pptx(Uint8List bytes) {
  final zip = ZipDecoder().decodeBytes(bytes);
  final slide = RegExp(r'^ppt/slides/slide(\d+)\.xml$');
  final slides = <(int, ArchiveFile)>[
    for (final f in zip.files)
      if (slide.firstMatch(f.name) case final m?) (int.parse(m.group(1)!), f),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  if (slides.isEmpty) throw const FormatException('No slides');
  return slides.map((s) => _paragraphs(_xml(s.$2), 'a:p', 'a:t')).join('\n');
}
