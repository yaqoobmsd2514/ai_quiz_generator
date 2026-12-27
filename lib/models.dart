import 'dart:typed_data';

enum QuizType {
  mcq('MCQs', 'Multiple choice', 'Multiple Choice Questions', '4 options with one correct answer'),
  short('Short', 'Short questions', 'Short Questions', 'Answered in a sentence or two'),
  long('Long', 'Long questions', 'Long Questions', 'Detailed, descriptive answers');

  const QuizType(this.label, this.chip, this.full, this.desc);
  final String label, chip, full, desc;
}

enum Difficulty {
  easy('Easy', 'Straight recall of facts from the document.'),
  medium('Medium', 'A mix of recall and understanding.'),
  hard('Hard', 'Deeper reasoning and applying ideas.');

  const Difficulty(this.label, this.hint);
  final String label, hint;
}

int _seq = 0;
String newId() => '${DateTime.now().microsecondsSinceEpoch}-${_seq++}';

class Question {
  Question({String? id, required this.text, this.options = const [], this.answer = 0, this.model = ''})
      : id = id ?? newId();

  final String id;
  String text;
  List<String> options;
  int answer;
  String model;

  Map<String, dynamic> toMap() => {'id': id, 'text': text, 'options': options, 'answer': answer, 'model': model};

  factory Question.fromMap(Map<String, dynamic> m) => Question(
        id: m['id'] as String?,
        text: m['text'] as String? ?? '',
        options: List<String>.from(m['options'] as List? ?? const []),
        answer: (m['answer'] as num?)?.toInt() ?? 0,
        model: m['model'] as String? ?? '',
      );
}

/// What the user asked for. Kept in memory only, so that "Generate Again" and
/// single question regeneration can reuse the same material.
class GenRequest {
  GenRequest({
    this.fileName,
    this.bytes,
    this.pastedText,
    required this.type,
    required this.count,
    required this.difficulty,
  });

  final String? fileName;
  final Uint8List? bytes;
  final String? pastedText;
  final QuizType type;
  final int count;
  final Difficulty difficulty;

  /// Filled after the first extraction.
  String? extractedText;

  String get sourceName => fileName ?? 'Pasted text';
}

class Quiz {
  Quiz({
    String? id,
    required this.title,
    required this.type,
    required this.difficulty,
    required this.source,
    required this.created,
    required this.questions,
    this.showAnswers = true,
    this.request,
  }) : id = id ?? newId();

  final String id;
  String title;
  final QuizType type;
  final Difficulty difficulty;
  final String source;
  final DateTime created;
  final List<Question> questions;
  bool showAnswers;
  GenRequest? request;

  Map<String, dynamic> toMap() => {
        'title': title,
        'type': type.name,
        'difficulty': difficulty.name,
        'source': source,
        'created': created.millisecondsSinceEpoch,
        'questions': questions.map((q) => q.toMap()).toList(),
      };

  factory Quiz.fromMap(String id, Map<String, dynamic> m) => Quiz(
        id: id,
        title: m['title'] as String? ?? 'Quiz',
        type: QuizType.values.asNameMap()[m['type']] ?? QuizType.mcq,
        difficulty: Difficulty.values.asNameMap()[m['difficulty']] ?? Difficulty.medium,
        source: m['source'] as String? ?? '',
        created: DateTime.fromMillisecondsSinceEpoch((m['created'] as num?)?.toInt() ?? 0),
        questions: [
          for (final q in (m['questions'] as List? ?? const [])) Question.fromMap(Map<String, dynamic>.from(q as Map)),
        ],
      );
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
String formatDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';
String plural(int n, String word) => '$n $word${n == 1 ? '' : (word.endsWith('z') ? 'zes' : 's')}';
