import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../theme.dart';
import 'common.dart';
import 'dialogs.dart';

/// Adds (question == null) or edits a question. Returns the saved values.
Future<Question?> showEditSheet(
  BuildContext context,
  QuizType type, [
  Question? question,
]) => showSheet<Question>(
  context,
  builder: (_) => _EditSheet(type: type, question: question),
);

class _EditSheet extends StatefulWidget {
  const _EditSheet({required this.type, this.question});
  final QuizType type;
  final Question? question;

  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  late final _text = TextEditingController(text: widget.question?.text);
  late final _model = TextEditingController(text: widget.question?.model);
  late final _options = List.generate(4, (i) {
    final o = widget.question?.options ?? const <String>[];
    return TextEditingController(text: i < o.length ? o[i] : '');
  });
  late int _answer = widget.question?.answer ?? 0;
  bool _tried = false;

  @override
  void dispose() {
    _text.dispose();
    _model.dispose();
    for (final c in _options) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(TextEditingController c) =>
      _tried && c.text.trim().isEmpty ? 'This field cannot be empty.' : null;

  void _save() {
    final mcq = widget.type == QuizType.mcq;
    final invalid =
        _text.text.trim().isEmpty ||
        (mcq && _options.any((c) => c.text.trim().isEmpty));
    if (invalid) {
      setState(() => _tried = true);
      return;
    }
    Navigator.pop(
      context,
      Question(
        id: widget.question?.id,
        text: _text.text.trim(),
        options: mcq ? [for (final c in _options) c.text.trim()] : const [],
        answer: mcq ? _answer : 0,
        model: mcq ? '' : _model.text.trim(),
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController c, {
    int minLines = 1,
    String? error,
  }) => TextField(
    controller: c,
    minLines: minLines,
    maxLines: minLines == 1 ? 3 : minLines + 4,
    textCapitalization: TextCapitalization.sentences,
    onChanged: (_) {
      if (_tried) setState(() {});
    },
    decoration: InputDecoration(
      labelText: label,
      errorText: error,
      alignLabelWithHint: true,
    ),
  );

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: widget.question == null ? 'Add question' : 'Edit question',
    footer: BigButton(label: 'Save', onPressed: _save),
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _field('Question', _text, minLines: 3, error: _required(_text)),
        if (widget.type == QuizType.mcq) ...[
          const SizedBox(height: 20),
          Text(
            'Options (select the correct answer)',
            style: context.tt.titleSmall,
          ),
          for (var i = 0; i < 4; i++)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                children: [
                  Semantics(
                    selected: _answer == i,
                    child: IconButton(
                      tooltip: 'Option ${'ABCD'[i]} is the correct answer',
                      onPressed: () => setState(() => _answer = i),
                      icon: Icon(
                        _answer == i
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: _answer == i
                            ? context.qc.primaryText
                            : context.cs.outline,
                      ),
                    ),
                  ),
                  Expanded(
                    child: _field(
                      'Option ${'ABCD'[i]}',
                      _options[i],
                      error: _required(_options[i]),
                    ),
                  ),
                ],
              ),
            ),
        ] else ...[
          const SizedBox(height: 14),
          _field(
            'Model answer (optional)',
            _model,
            minLines: widget.type == QuizType.long ? 5 : 2,
          ),
        ],
      ],
    ),
  );
}
