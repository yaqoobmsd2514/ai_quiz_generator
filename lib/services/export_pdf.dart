import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models.dart';

/// Font files used by the exported paper.
class PdfFonts {
  PdfFonts(this.serif, this.serifSemi, this.serifBold, this.sans, this.sansBold, this.sansExtra, this.fallback);
  final pw.Font serif, serifSemi, serifBold, sans, sansBold, sansExtra, fallback;

  static Future<PdfFonts> load() async {
    Future<pw.Font> f(String n) async => pw.Font.ttf(await rootBundle.load('assets/fonts/$n.ttf'));
    return PdfFonts(
      await f('SourceSerif4-Regular'),
      await f('SourceSerif4-SemiBold'),
      await f('SourceSerif4-Bold'),
      await f('PlusJakartaSans-Regular'),
      await f('PlusJakartaSans-Bold'),
      await f('PlusJakartaSans-ExtraBold'),
      await f('DejaVuSans'),
    );
  }
}

const _accent = PdfColor.fromInt(0xFF4338CA);
const _ink = PdfColor.fromInt(0xFF1B1B2F);
const _grey = PdfColor.fromInt(0xFF6A6A82);
const _line = PdfColor.fromInt(0xFFD4D4E4);
const _tint = PdfColor.fromInt(0xFFEEF0FF);

// The design is drawn on a 794 px wide page; A4 is 595 pt wide.
const _k = 0.75;

Future<Uint8List> buildPdf(Quiz quiz, {required bool answers, PdfFonts? fonts}) async {
  final f = fonts ?? await PdfFonts.load();
  pw.TextStyle s(pw.Font font, double px, {PdfColor color = _ink, double spacing = 0}) => pw.TextStyle(
        font: font,
        fontFallback: [f.fallback],
        fontSize: px * _k,
        color: color,
        letterSpacing: spacing,
      );

  final doc = pw.Document(title: quiz.title, creator: 'AI Quiz Generator');

  pw.Widget metaCell(String label, String value, int flex, {bool last = false}) => pw.Expanded(
        flex: flex,
        child: pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: last
              ? null
              : const pw.BoxDecoration(border: pw.Border(right: pw.BorderSide(color: _line, width: .75))),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(label.toUpperCase(), style: s(f.sansBold, 9.5, color: _grey, spacing: .7)),
            pw.SizedBox(height: 2),
            pw.Text(value, style: s(f.sansBold, 12), maxLines: 2),
          ]),
        ),
      );

  pw.Widget blank(String label, int flex, {String? suffix}) => pw.Expanded(
        flex: flex,
        child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
          pw.Text(label, style: s(f.sansBold, 12.5)),
          pw.SizedBox(width: 6),
          pw.Expanded(child: pw.Container(height: .75, color: _grey)),
          if (suffix != null) pw.Text(' $suffix', style: s(f.sansBold, 12.5)),
        ]),
      );

  final header = <pw.Widget>[
    pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
      pw.Text('AI QUIZ GENERATOR', style: s(f.sansBold, 11, color: _grey, spacing: 1.2)),
      if (answers)
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: pw.BoxDecoration(
              border: pw.Border.all(color: _accent, width: .9), borderRadius: pw.BorderRadius.circular(3)),
          child: pw.Text('ANSWER KEY', style: s(f.sansBold, 10, color: _accent, spacing: .8)),
        ),
    ]),
    pw.SizedBox(height: 9),
    pw.Text(quiz.title, style: s(f.serifBold, 31)),
    pw.SizedBox(height: 10),
    pw.Container(
      decoration: pw.BoxDecoration(
          border: pw.Border.all(color: _line, width: .75), borderRadius: pw.BorderRadius.circular(4)),
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        metaCell('Type', quiz.type.full, 15),
        metaCell('Difficulty', quiz.difficulty.label, 10),
        metaCell('Questions', '${quiz.questions.length}', 10),
        metaCell('Source', quiz.source, 17, last: true),
      ]),
    ),
    pw.SizedBox(height: 15),
    pw.Row(children: [
      blank('Name', 16),
      pw.SizedBox(width: 20),
      blank('Date', 10),
      pw.SizedBox(width: 20),
      blank('Score', 8, suffix: '/ ${quiz.questions.length}'),
    ]),
    pw.SizedBox(height: 13),
    pw.Row(children: [
      pw.Container(width: 54, height: 2.25, color: _accent),
      pw.Expanded(child: pw.Container(height: 2.25, color: _line)),
    ]),
    pw.SizedBox(height: 14),
  ];

  pw.Widget option(int k, Question q) {
    final right = answers && k == q.answer;
    return pw.Container(
      padding: const pw.EdgeInsets.fromLTRB(5, 2, 4, 2),
      decoration: right
          ? const pw.BoxDecoration(color: _tint, border: pw.Border(left: pw.BorderSide(color: _accent, width: 2.25)))
          : null,
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.SizedBox(width: 18, child: pw.Text('${'ABCD'[k]}.', style: s(f.sansBold, 12.5, color: _grey))),
        pw.Expanded(
          child: pw.RichText(
            text: pw.TextSpan(children: [
              pw.TextSpan(text: q.options[k], style: s(right ? f.serifBold : f.serif, 14)),
              if (right) pw.TextSpan(text: '  (correct)', style: s(f.sansBold, 12, color: _accent)),
            ]),
          ),
        ),
      ]),
    );
  }

  // A Row cannot be split by MultiPage, so each question stays on one page.
  pw.Widget question(int i, Question q) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 18),
        child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Container(
            width: 21,
            height: 21,
            alignment: pw.Alignment.center,
            decoration: pw.BoxDecoration(
                border: pw.Border.all(color: _accent, width: 1), borderRadius: pw.BorderRadius.circular(4)),
            child: pw.Text('${i + 1}', style: s(f.sansExtra, 12.5, color: _accent)),
          ),
          pw.SizedBox(width: 10),
          pw.Expanded(
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
              pw.Text(q.text, style: s(f.serifSemi, 15)),
              if (quiz.type == QuizType.mcq) ...[
                pw.SizedBox(height: 6),
                for (var k = 0; k < q.options.length; k++) option(k, q),
                if (answers)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 6),
                    child: pw.Text('Answer: ${'ABCD'[q.answer]}', style: s(f.sansExtra, 12, color: _accent)),
                  ),
              ] else ...[
                pw.SizedBox(height: 8),
                pw.Text('ANSWER:', style: s(f.sansExtra, 11, color: _grey, spacing: .8)),
                if (answers)
                  pw.Container(
                    margin: const pw.EdgeInsets.only(top: 6),
                    padding: const pw.EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                    decoration: const pw.BoxDecoration(
                        color: _tint, border: pw.Border(left: pw.BorderSide(color: _accent, width: 2.25))),
                    child: pw.Text(q.model.isEmpty ? 'No model answer added.' : q.model, style: s(f.serif, 13.5)),
                  )
                else
                  for (var n = 0; n < (quiz.type == QuizType.short ? 1 : 5); n++)
                    pw.Container(
                      height: 24,
                      decoration: const pw.BoxDecoration(
                          border: pw.Border(bottom: pw.BorderSide(color: _grey, width: .5))),
                    ),
              ],
            ]),
          ),
        ]),
      );

  doc.addPage(
    pw.MultiPage(
      maxPages: 200,
      pageFormat: PdfPageFormat.a4,
      // 19 mm sides, 17 mm top; the footer sits inside the 22 mm bottom margin.
      margin: const pw.EdgeInsets.fromLTRB(
          19 * PdfPageFormat.mm, 17 * PdfPageFormat.mm, 19 * PdfPageFormat.mm, 10 * PdfPageFormat.mm),
      footer: (context) => pw.Container(
        margin: const pw.EdgeInsets.only(top: 8),
        padding: const pw.EdgeInsets.only(top: 7),
        decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: _line, width: .75))),
        child: pw.Row(children: [
          pw.Expanded(child: pw.Text('Source: ${quiz.source}', style: s(f.sans, 10.5, color: _grey), maxLines: 1)),
          pw.SizedBox(width: 15),
          pw.Text('Page ${context.pageNumber} of ${context.pagesCount}', style: s(f.sans, 10.5, color: _grey)),
        ]),
      ),
      build: (context) => [
        ...header,
        for (var i = 0; i < quiz.questions.length; i++) question(i, quiz.questions[i]),
      ],
    ),
  );
  return doc.save();
}
