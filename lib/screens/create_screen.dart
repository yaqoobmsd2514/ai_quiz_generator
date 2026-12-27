import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../theme.dart';
import '../validation.dart';
import '../widgets/common.dart';
import 'generating_screen.dart';

class CreateScreen extends StatefulWidget {
  const CreateScreen({super.key});

  @override
  State<CreateScreen> createState() => _CreateScreenState();
}

class _CreateScreenState extends State<CreateScreen> {
  bool _textMode = false;
  String? _fileName;
  Uint8List? _bytes;
  bool _picking = false;
  final _text = TextEditingController();
  final _custom = TextEditingController();
  QuizType? _type;
  int _chip = 10;
  Difficulty _difficulty = Difficulty.medium;
  String? _fileError, _textError, _typeError, _countError;
  final _keys = List.generate(3, (_) => GlobalKey());

  @override
  void dispose() {
    _text.dispose();
    _custom.dispose();
    super.dispose();
  }

  void _toast(String m) =>
      showToast(context, m, kind: ToastKind.error, bottom: 130);

  Future<void> _pick() async {
    if (_picking) return;
    setState(() => _picking = true);
    String? error;
    try {
      // Unsupported types are allowed through so the app can explain why.
      final file = await FilePicker.pickFile();
      if (file != null) {
        final size = await file.length();
        error = validateFile(file.name, size ?? 0);
        final bytes = error == null ? await file.readAsBytes() : null;
        if (!mounted) return;
        setState(() {
          _fileName = error == null ? file.name : null;
          _bytes = bytes;
          _fileError = error;
        });
      }
    } catch (e) {
      debugPrint('Pick failed: $e');
      error = GenericErrors.pick;
      if (mounted) setState(() => _fileError = error);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
    if (mounted && error != null) _toast(error);
  }

  Future<void> _generate() async {
    FocusScope.of(context).unfocus();
    final (count, countError) = parseCount(_custom.text, _chip);
    setState(() {
      _fileError = !_textMode && _bytes == null
          ? 'Please upload a document (or switch to "Add text") first.'
          : null;
      _textError = _textMode ? validateText(_text.text) : null;
      _typeError = _type == null ? 'Please choose a question type.' : null;
      _countError = countError;
    });
    final first = _fileError ?? _textError ?? _typeError ?? _countError;
    if (first != null) {
      final step = (_fileError ?? _textError) != null
          ? 0
          : (_typeError != null ? 1 : 2);
      final target = _keys[step].currentContext;
      if (target != null)
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 250),
        );
      _toast(first);
      return;
    }
    final request = GenRequest(
      fileName: _textMode ? null : _fileName,
      bytes: _textMode ? null : _bytes,
      pastedText: _textMode ? _text.text.trim() : null,
      type: _type!,
      count: count!,
      difficulty: _difficulty,
    );
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => GeneratingScreen(request: request)),
    );
    if (result == 'pick' && mounted) {
      setState(() {
        _fileName = null;
        _bytes = null;
      });
      await _pick();
    }
  }

  Widget _step(int n, String title, List<Widget> children) => Padding(
    key: _keys[n - 1],
    padding: const EdgeInsets.only(bottom: 20),
    child: AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: context.cs.primary,
                child: Text(
                  '$n',
                  style: TextStyle(
                    color: context.cs.onPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(title, style: context.tt.titleMedium)),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    ),
  );

  List<Widget> _source() {
    if (_textMode) {
      return [
        TextField(
          controller: _text,
          minLines: 8,
          maxLines: 12,
          maxLength: maxTextLength,
          onChanged: (v) => setState(() {
            if (_textError != null && v.trim().length >= minTextLength)
              _textError = null;
          }),
          decoration: InputDecoration(
            hintText: 'Type or paste your study notes here…',
            errorText: _textError,
            helperText: 'At least 50 characters',
          ),
        ),
      ];
    }
    if (_bytes != null) {
      final ext = extensionOf(_fileName!);
      final qc = context.qc;
      final (fg, bg) = switch (ext) {
        'pdf' => (qc.pdf, qc.pdfSurface),
        'pptx' => (qc.pptx, qc.pptxSurface),
        'doc' || 'docx' => (qc.doc, qc.docSurface),
        _ => (qc.txt, qc.txtSurface),
      };
      return [
        Row(
          children: [
            Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                ext.toUpperCase(),
                style: context.tt.labelSmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_fileName!, style: context.tt.titleSmall),
                  Text(
                    '${ext.toUpperCase()} · ${formatSize(_bytes!.length)}',
                    style: context.tt.bodyMedium?.copyWith(
                      color: context.cs.onSurfaceVariant,
                    ),
                  ),
                  Row(
                    children: [
                      Icon(Icons.check, size: 14, color: qc.correct),
                      const SizedBox(width: 4),
                      Text(
                        'Ready to use',
                        style: context.tt.labelSmall?.copyWith(
                          color: qc.correctInk,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Remove document',
              onPressed: () => setState(() {
                _fileName = null;
                _bytes = null;
              }),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: _picking ? null : _pick,
            child: const Text('Change document'),
          ),
        ),
      ];
    }
    return [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _fileError == null
              ? context.cs.surface
              : context.cs.errorContainer,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _fileError == null ? context.cs.outline : context.cs.error,
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Icon(
              Icons.cloud_upload_outlined,
              size: 34,
              color: context.qc.primaryText,
            ),
            const SizedBox(height: 8),
            Text('Choose your study material', style: context.tt.titleSmall),
            Text(
              'PDF, PPTX, DOC, DOCX or TXT • up to 20 MB',
              textAlign: TextAlign.center,
              style: context.tt.bodyMedium?.copyWith(
                color: context.cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            BigButton(
              label: 'Upload Document',
              icon: Icons.cloud_upload_outlined,
              loading: _picking,
              onPressed: _pick,
            ),
          ],
        ),
      ),
      if (_fileError != null) ErrorText(_fileError!),
    ];
  }

  Widget _typeCard(QuizType t) {
    final on = _type == t;
    final cs = context.cs;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: on,
        child: Material(
          color: on ? cs.primaryContainer : cs.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: on ? cs.primary : cs.outlineVariant,
              width: on ? 2 : 1.5,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() {
              _type = t;
              _typeError = null;
            }),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(typeIcon(t), color: context.qc.primaryText),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.full, style: context.tt.titleSmall),
                        Text(
                          t.desc,
                          style: context.tt.bodyMedium?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    on ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: on ? context.qc.primaryText : cs.outline,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (count, _) = parseCount(_custom.text, _chip);
    final source = _textMode
        ? (_text.text.trim().isEmpty ? 'No text yet' : 'Pasted text')
        : (_fileName ?? 'No document yet');
    return Scaffold(
      appBar: AppBar(title: const Text('Create Quiz')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Page720(
                children: [
                  _step(1, 'Upload study material', [
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(
                          value: false,
                          icon: Icon(Icons.cloud_upload_outlined),
                          label: Text('Upload file'),
                        ),
                        ButtonSegment(
                          value: true,
                          icon: Icon(Icons.edit_outlined),
                          label: Text('Add text'),
                        ),
                      ],
                      selected: {_textMode},
                      onSelectionChanged: (s) => setState(() {
                        _textMode = s.first;
                        _fileError = _textError = null;
                      }),
                    ),
                    const SizedBox(height: 14),
                    ..._source(),
                    const SizedBox(height: 10),
                    Text(
                      'Questions come only from your ${_textMode ? 'text' : 'document'}.',
                      style: context.tt.bodyMedium?.copyWith(
                        color: context.cs.onSurfaceVariant,
                      ),
                    ),
                  ]),
                  _step(2, 'Choose question type', [
                    for (final t in QuizType.values) _typeCard(t),
                    if (_typeError != null) ErrorText(_typeError!),
                  ]),
                  _step(3, 'Number of questions and difficulty', [
                    Text('Number of questions', style: context.tt.titleSmall),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final n in [5, 10, 15, 20])
                          ChoiceChip(
                            label: Text('$n'),
                            selected: _custom.text.isEmpty && _chip == n,
                            onSelected: (_) => setState(() {
                              _chip = n;
                              _custom.clear();
                              _countError = null;
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _custom,
                      keyboardType: TextInputType.number,
                      inputFormatters: [LengthLimitingTextInputFormatter(4)],
                      onChanged: (_) => setState(() => _countError = null),
                      decoration: InputDecoration(
                        labelText: 'Or enter a number (1 to 50)',
                        errorText: _countError,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text('Difficulty', style: context.tt.titleSmall),
                    const SizedBox(height: 8),
                    SegmentedButton<Difficulty>(
                      segments: [
                        for (final d in Difficulty.values)
                          ButtonSegment(value: d, label: Text(d.label)),
                      ],
                      selected: {_difficulty},
                      onSelectionChanged: (s) =>
                          setState(() => _difficulty = s.first),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _difficulty.hint,
                      style: context.tt.bodyMedium?.copyWith(
                        color: context.cs.onSurfaceVariant,
                      ),
                    ),
                  ]),
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: context.cs.surfaceContainerLowest,
                border: Border(
                  top: BorderSide(color: context.cs.outlineVariant),
                ),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column720(
                child: Column(
                  children: [
                    Text(
                      '$source · ${_type?.label ?? 'No type yet'} · ${count ?? '?'} · ${_difficulty.label}',
                      style: context.tt.bodyMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    BigButton(
                      label: 'Generate Quiz',
                      icon: Icons.auto_awesome,
                      onPressed: _generate,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

abstract final class GenericErrors {
  static const pick =
      'This file could not be opened. Please choose another one.';
}
