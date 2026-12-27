import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../models.dart';

const _w = 'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
    'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"';
const _head = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
const _rel = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
const _serif = 'Source Serif 4';
const _sans = 'Plus Jakarta Sans';

String xmlEscape(String s) => s
    .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

String _run(String text, {bool bold = false, String? color, int? size, String? font}) {
  final props = [
    if (font != null) '<w:rFonts w:ascii="$font" w:hAnsi="$font" w:cs="$font"/>',
    if (bold) '<w:b/>',
    if (color != null) '<w:color w:val="$color"/>',
    if (size != null) '<w:sz w:val="$size"/>',
  ].join();
  final body = text.split('\n').map((l) => '<w:t xml:space="preserve">${xmlEscape(l)}</w:t>').join('<w:br/>');
  return '<w:r>${props.isEmpty ? '' : '<w:rPr>$props</w:rPr>'}$body</w:r>';
}

/// Child elements of pPr follow the order required by the schema.
String _p(String runs, {String? style, bool keep = false, String border = '', String shade = '', int? indent, int? after}) {
  final props = [
    if (style != null) '<w:pStyle w:val="$style"/>',
    if (keep) '<w:keepNext/><w:keepLines/>',
    border,
    shade,
    if (after != null) '<w:spacing w:after="$after"/>',
    if (indent != null) '<w:ind w:left="$indent"/>',
  ].join();
  return '<w:p>${props.isEmpty ? '' : '<w:pPr>$props</w:pPr>'}$runs</w:p>';
}

String _cell(String label, String value, int width) => '<w:tc><w:tcPr><w:tcW w:w="$width" w:type="dxa"/></w:tcPr>'
    '${_p(_run(label.toUpperCase(), bold: true, color: '6A6A82', size: 15), after: 0)}'
    '${_p(_run(value, bold: true, size: 18), after: 0)}</w:tc>';

String documentXml(Quiz quiz, {required bool answers}) {
  final b = StringBuffer();
  b.write(_p(_run('AI QUIZ GENERATOR${answers ? '   |   ANSWER KEY' : ''}',
      bold: true, color: answers ? '4338CA' : '6A6A82', size: 17, font: _sans)));
  b.write(_p(_run(quiz.title), style: 'Title'));

  const widths = [2900, 1900, 1800, 3150];
  const edge = 'w:val="single" w:sz="4" w:color="D4D4E4"';
  b.write('<w:tbl><w:tblPr><w:tblW w:w="9750" w:type="dxa"/><w:tblBorders>'
      '<w:top $edge/><w:left $edge/><w:bottom $edge/><w:right $edge/><w:insideV $edge/>'
      '</w:tblBorders></w:tblPr><w:tblGrid>${widths.map((w) => '<w:gridCol w:w="$w"/>').join()}</w:tblGrid><w:tr>'
      '${_cell('Type', quiz.type.full, widths[0])}${_cell('Difficulty', quiz.difficulty.label, widths[1])}'
      '${_cell('Questions', '${quiz.questions.length}', widths[2])}${_cell('Source', quiz.source, widths[3])}'
      '</w:tr></w:tbl>');

  b.write(_p(
    _run('Name ____________________      Date ____________      Score ______ / ${quiz.questions.length}',
        bold: true, size: 20, font: _sans),
    border: '<w:pBdr><w:bottom w:val="single" w:sz="18" w:space="10" w:color="4338CA"/></w:pBdr>',
    after: 280,
  ));

  for (var i = 0; i < quiz.questions.length; i++) {
    final q = quiz.questions[i];
    b.write(_p(_run('Question ${i + 1}'), style: 'Heading2', keep: true));
    b.write(_p(_run(q.text, bold: true), keep: true));
    if (quiz.type == QuizType.mcq) {
      for (var k = 0; k < q.options.length; k++) {
        final right = answers && k == q.answer;
        b.write(_p(
          _run('${'ABCD'[k]}.  ${q.options[k]}${right ? '  (correct)' : ''}', bold: right),
          keep: answers || k < q.options.length - 1,
          shade: right ? '<w:shd w:val="clear" w:color="auto" w:fill="EEF0FF"/>' : '',
          indent: 360,
          after: k == q.options.length - 1 && !answers ? 280 : 40,
        ));
      }
      if (answers) {
        b.write(_p(_run('Answer: ${'ABCD'[q.answer]}', bold: true, color: '4338CA', size: 19, font: _sans), after: 280));
      }
    } else {
      b.write(_p(_run('ANSWER:', bold: true, color: '6A6A82', size: 17, font: _sans), keep: true));
      if (answers) {
        b.write(_p(
          _run(q.model.isEmpty ? 'No model answer added.' : q.model),
          border: '<w:pBdr><w:left w:val="single" w:sz="18" w:space="8" w:color="4338CA"/></w:pBdr>',
          shade: '<w:shd w:val="clear" w:color="auto" w:fill="F3F4FF"/>',
          indent: 200,
          after: 280,
        ));
      } else {
        final lines = quiz.type == QuizType.short ? 1 : 5;
        for (var n = 0; n < lines; n++) {
          // A table of ruled rows keeps identical borders from being merged.
          b.write(_p(_run('_' * 72, color: 'B8B8CC'), keep: n < lines - 1, after: n == lines - 1 ? 280 : 120));
        }
      }
    }
  }

  return '$_head<w:document $_w><w:body>$b'
      '<w:sectPr><w:footerReference w:type="default" r:id="rId2"/>'
      '<w:pgSz w:w="11906" w:h="16838"/>'
      '<w:pgMar w:top="964" w:right="1077" w:bottom="1247" w:left="1077" w:header="567" w:footer="567" w:gutter="0"/>'
      '</w:sectPr></w:body></w:document>';
}

String _footerXml(String source) {
  String field(String name) => '<w:fldSimple w:instr=" $name "><w:r><w:t>1</w:t></w:r></w:fldSimple>';
  return '$_head<w:ftr $_w><w:p><w:pPr><w:pStyle w:val="Footer"/><w:tabs><w:tab w:val="right" w:pos="9750"/></w:tabs></w:pPr>'
      '${_run('Source: $source')}<w:r><w:tab/></w:r>${_run('Page ')}${field('PAGE')}${_run(' of ')}${field('NUMPAGES')}'
      '</w:p></w:ftr>';
}

String _style(String id, String name, int size, {String? font, String? color, bool bold = false, int after = 120}) =>
    '<w:style w:type="paragraph" w:styleId="$id"><w:name w:val="$name"/><w:basedOn w:val="Normal"/><w:qFormat/>'
    '<w:pPr><w:spacing w:after="$after"/></w:pPr><w:rPr>'
    '${font == null ? '' : '<w:rFonts w:ascii="$font" w:hAnsi="$font" w:cs="$font"/>'}'
    '${bold ? '<w:b/>' : ''}${color == null ? '' : '<w:color w:val="$color"/>'}<w:sz w:val="$size"/></w:rPr></w:style>';

final _styles = '$_head<w:styles $_w><w:docDefaults><w:rPrDefault><w:rPr>'
    '<w:rFonts w:ascii="$_serif" w:hAnsi="$_serif" w:cs="$_serif"/><w:sz w:val="22"/></w:rPr></w:rPrDefault>'
    '</w:docDefaults><w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/>'
    '<w:pPr><w:spacing w:after="80"/></w:pPr></w:style>'
    '${_style('Title', 'Title', 46, bold: true, after: 200)}'
    '${_style('Heading2', 'heading 2', 20, font: _sans, color: '4338CA', bold: true, after: 60)}'
    '${_style('Footer', 'footer', 16, font: _sans, color: '6A6A82', after: 0)}'
    '</w:styles>';

/// Font substitutes for computers that do not have the two design fonts.
const _fontTable = '$_head<w:fonts $_w>'
    '<w:font w:name="$_serif"><w:altName w:val="Cambria"/><w:family w:val="roman"/></w:font>'
    '<w:font w:name="$_sans"><w:altName w:val="Calibri"/><w:family w:val="swiss"/></w:font></w:fonts>';

Uint8List buildDocx(Quiz quiz, {required bool answers}) {
  const type = 'application/vnd.openxmlformats-officedocument.wordprocessingml';
  final parts = <String, String>{
    '[Content_Types].xml': '$_head<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/word/document.xml" ContentType="$type.document.main+xml"/>'
        '<Override PartName="/word/styles.xml" ContentType="$type.styles+xml"/>'
        '<Override PartName="/word/footer1.xml" ContentType="$type.footer+xml"/>'
        '<Override PartName="/word/fontTable.xml" ContentType="$type.fontTable+xml"/></Types>',
    '_rels/.rels': '$_head<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="$_rel/officeDocument" Target="word/document.xml"/></Relationships>',
    'word/_rels/document.xml.rels':
        '$_head<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            '<Relationship Id="rId1" Type="$_rel/styles" Target="styles.xml"/>'
            '<Relationship Id="rId2" Type="$_rel/footer" Target="footer1.xml"/>'
            '<Relationship Id="rId3" Type="$_rel/fontTable" Target="fontTable.xml"/></Relationships>',
    'word/document.xml': documentXml(quiz, answers: answers),
    'word/styles.xml': _styles,
    'word/footer1.xml': _footerXml(quiz.source),
    'word/fontTable.xml': _fontTable,
  };
  final zip = Archive();
  parts.forEach((name, content) => zip.addFile(ArchiveFile.bytes(name, utf8.encode(content))));
  return ZipEncoder().encodeBytes(zip);
}
