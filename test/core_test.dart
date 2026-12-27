import 'dart:convert';
import 'dart:typed_data';

import 'package:ai_quiz_generator/models.dart';
import 'package:ai_quiz_generator/services/errors.dart';
import 'package:ai_quiz_generator/services/export_docx.dart';
import 'package:ai_quiz_generator/services/export_pdf.dart';
import 'package:ai_quiz_generator/services/gemini_service.dart';
import 'package:ai_quiz_generator/services/text_extractor.dart';
import 'package:ai_quiz_generator/validation.dart';
import 'package:flutter_test/flutter_test.dart';

Quiz sample(QuizType type) => Quiz(
      title: 'Transport <Layer> & Basics',
      type: type,
      difficulty: Difficulty.medium,
      source: 'notes.pdf',
      created: DateTime(2026, 12, 12),
      questions: [
        for (var i = 0; i < 30; i++)
          Question(text: 'What is TCP? ($i)', options: ['A', 'B', 'C', 'D'], answer: 2, model: 'A protocol.'),
      ],
    );

String reply(Object questions) => jsonEncode({
      'candidates': [
        {
          'content': {
            'parts': [
              {'text': jsonEncode({'questions': questions})}
            ]
          }
        }
      ]
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('file, text and count validation', () {
    expect(validateFile('a.pdf', 100), isNull);
    expect(validateFile('a.png', 100), contains('Unsupported'));
    expect(validateFile('a.txt', 0), contains('empty'));
    expect(validateFile('a.pdf', maxFileBytes + 1), contains('too large'));
    expect(validateText('short'), isNotNull);
    expect(parseCount('', 10), (10, null));
    expect(parseCount('75', 10).$2, contains('between'));
    expect(parseCount('abc', 10).$2, contains('whole'));
  });

  test('parses AI replies and rejects bad ones', () {
    final ok = GeminiService.parseResponse(
        reply([
          {'question': 'Q?', 'options': ['a', 'b', 'c', 'd'], 'answer': 1},
          {'question': 'bad', 'options': ['a'], 'answer': 9},
        ]),
        QuizType.mcq,
        5);
    expect(ok, hasLength(1));
    Matcher fails(GenError e) => throwsA(isA<GenException>().having((x) => x.error, 'error', e));
    expect(() => GeminiService.parseResponse(reply([]), QuizType.mcq, 5), fails(GenError.notEnough));
    expect(() => GeminiService.parseResponse('nonsense', QuizType.mcq, 5), fails(GenError.unreadable));
  });

  test('DOCX export can be read back', () {
    for (final type in QuizType.values) {
      for (final answers in [true, false]) {
        final bytes = buildDocx(sample(type), answers: answers);
        final out = extractText(('quiz.docx', bytes));
        expect(out.error, isNull);
        expect(out.text, contains('Transport <Layer> & Basics'));
      }
    }
  });

  test('PDF export can be read back', () async {
    for (final type in QuizType.values) {
      final bytes = await buildPdf(sample(type), answers: true);
      expect(extractText(('quiz.pdf', bytes)).error, isNull);
    }
  });

  test('text extraction errors', () {
    expect(extractText(('a.txt', Uint8List.fromList(utf8.encode('tiny')))).error, GenError.noText);
    expect(extractText(('a.docx', Uint8List.fromList([1, 2, 3]))).error, GenError.damaged);
    expect(extractText(('a.doc', Uint8List(600))).error, GenError.damaged);
  });

  test('quiz survives a round trip', () {
    final q = sample(QuizType.mcq);
    final back = Quiz.fromMap(q.id, q.toMap());
    expect(back.title, q.title);
    expect(back.questions.length, 30);
    expect(back.questions.first.answer, 2);
  });
}
