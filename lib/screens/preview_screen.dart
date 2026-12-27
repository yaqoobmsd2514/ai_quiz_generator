import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../services/errors.dart';
import '../services/gemini_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import '../widgets/download_sheet.dart';
import '../widgets/edit_sheet.dart';
import 'generating_screen.dart';

class PreviewScreen extends StatefulWidget {
  const PreviewScreen({
    super.key,
    required this.quiz,
    this.fromHistory = false,
  });
  final Quiz quiz;
  final bool fromHistory;

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  final _scroll = ScrollController();
  final _regenerating = <String>{};
  bool _saved = false;
  Timer? _savedTimer;

  Quiz get quiz => widget.quiz;

  @override
  void dispose() {
    _savedTimer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  /// Changes autosave; show "Saved" for a moment.
  void _markSaved() {
    appState.save(quiz);
    if (!mounted) return;
    setState(() => _saved = true);
    _savedTimer?.cancel();
    _savedTimer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _saved = false);
    });
  }

  void _toast(
    String m, {
    ToastKind kind = ToastKind.info,
    String? action,
    VoidCallback? onAction,
  }) => showToast(
    context,
    m,
    kind: kind,
    actionLabel: action,
    onAction: onAction,
    bottom: 96,
  );

  Future<void> _rename() async {
    final title = await renameDialog(context, quiz.title);
    if (title == null) return;
    quiz.title = title;
    _markSaved();
  }

  Future<void> _add() async {
    final q = await showEditSheet(context, quiz.type);
    if (q == null) return;
    quiz.questions.add(q);
    _markSaved();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _edit(Question q) async {
    final next = await showEditSheet(context, quiz.type, q);
    if (next == null) return;
    final i = quiz.questions.indexWhere((x) => x.id == q.id);
    if (i < 0) return;
    quiz.questions[i] = next;
    _markSaved();
  }

  Future<void> _delete(Question q, int number) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete question?',
      body: 'Question $number will be removed from this quiz.',
      action: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    quiz.questions.removeWhere((x) => x.id == q.id);
    _markSaved();
  }

  Future<void> _regenerate(Question q) async {
    final r = quiz.request;
    final material = r?.extractedText ?? r?.pastedText;
    if (material == null) return;
    setState(() => _regenerating.add(q.id));
    try {
      final next = await GeminiService().generate(
        material: material,
        type: quiz.type,
        count: 1,
        difficulty: quiz.difficulty,
        avoid: [for (final x in quiz.questions) x.text],
      );
      final i = quiz.questions.indexWhere((x) => x.id == q.id);
      if (i >= 0) {
        quiz.questions[i] = next.first;
        _markSaved();
        if (mounted) _toast('Question ${i + 1} has been replaced.');
      }
    } on GenException catch (e) {
      if (mounted) _toast(e.error.message, kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => _regenerating.remove(q.id));
    }
  }

  Future<void> _again() async {
    final ok = await confirmDialog(
      context,
      title: 'Generate a new quiz?',
      body:
          'This creates a fresh set of questions from the same material. Your current quiz stays in your history.',
      action: 'Generate',
    );
    if (!ok || !mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<String>(
        builder: (_) => GeneratingScreen(request: quiz.request!),
      ),
    );
  }

  Future<void> _download() async {
    if (quiz.questions.isEmpty) {
      _toast(
        'Add at least one question before downloading.',
        kind: ToastKind.error,
      );
      return;
    }
    final out = await showDownloadSheet(context, quiz);
    if (out == null || !mounted) return;
    switch (out.$1) {
      case DownloadResult.saved:
        _toast('${out.$2} saved successfully.', kind: ToastKind.ok);
      case DownloadResult.failed:
        _toast(
          'The file could not be saved. Check your storage space and try again.',
          kind: ToastKind.error,
          action: 'Try again',
          onAction: _download,
        );
      case DownloadResult.cancelled:
        break;
    }
  }

  Widget _header() {
    final muted = context.cs.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(quiz.title, style: context.tt.headlineSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Chip(
              avatar: Icon(typeIcon(quiz.type), size: 14),
              label: Text(quiz.type.chip),
            ),
            Chip(label: Text(quiz.difficulty.label)),
            Chip(label: Text(plural(quiz.questions.length, 'question'))),
            if (_saved)
              Semantics(
                liveRegion: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check, size: 14, color: context.qc.correct),
                    const SizedBox(width: 4),
                    Text(
                      'Saved',
                      style: context.tt.labelSmall?.copyWith(
                        color: context.qc.correctInk,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Made from ${quiz.source}',
          style: context.tt.bodyMedium?.copyWith(color: muted),
        ),
        const SizedBox(height: 14),
        AppCard(
          padding: const EdgeInsets.all(4),
          child: Material(
            type: MaterialType.transparency,
            child: SwitchListTile(
              title: Text('Show answers', style: context.tt.titleSmall),
              subtitle: Text(
                'Preview only; choose again when downloading',
                style: context.tt.bodyMedium,
              ),
              value: quiz.showAnswers,
              onChanged: (v) => setState(() => quiz.showAnswers = v),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (widget.fromHistory || quiz.request == null)
          const InfoBanner(
            'Opened from history: single-question regeneration needs the original document, so it is available only right after generating.',
          )
        else
          BigButton(
            label: 'Generate Again',
            icon: Icons.auto_awesome,
            secondary: true,
            onPressed: _again,
          ),
      ],
    );
  }

  Widget _card(Question q, int i) {
    final n = i + 1;
    final busy = _regenerating.contains(q.id);
    final qc = context.qc;
    final muted = context.cs.onSurfaceVariant;
    return Padding(
      key: ValueKey(q.id),
      padding: const EdgeInsets.only(top: 16),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Question $n',
                    style: context.tt.titleSmall?.copyWith(
                      color: qc.primaryText,
                    ),
                  ),
                ),
                if (busy)
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        semanticsLabel: 'Regenerating question $n',
                      ),
                    ),
                  )
                else ...[
                  if (!widget.fromHistory && quiz.request != null)
                    IconButton(
                      tooltip: 'Regenerate question $n',
                      onPressed: () => _regenerate(q),
                      icon: const Icon(Icons.refresh, size: 20),
                    ),
                  IconButton(
                    tooltip: 'Edit question $n',
                    onPressed: () => _edit(q),
                    icon: const Icon(Icons.edit_outlined, size: 20),
                  ),
                  IconButton(
                    tooltip: 'Delete question $n',
                    onPressed: () => _delete(q, n),
                    icon: Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: context.cs.error,
                    ),
                  ),
                ],
              ],
            ),
            Text(q.text, style: questionStyle(context)),
            if (quiz.type == QuizType.mcq)
              for (var k = 0; k < q.options.length; k++) _option(q, k)
            else ...[
              const SizedBox(height: 14),
              Text(
                'ANSWER:',
                style: context.tt.labelSmall?.copyWith(
                  color: muted,
                  letterSpacing: .7,
                ),
              ),
              if (quiz.showAnswers)
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: qc.correctSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    q.model.isEmpty ? 'No model answer added.' : q.model,
                    style: optionStyle(context),
                  ),
                )
              else
                for (
                  var line = 0;
                  line < (quiz.type == QuizType.short ? 1 : 3);
                  line++
                )
                  Container(
                    height: 30,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: context.cs.outline),
                      ),
                    ),
                  ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _option(Question q, int k) {
    final right = quiz.showAnswers && k == q.answer;
    final qc = context.qc;
    return Semantics(
      label: right ? 'Correct answer' : null,
      child: Container(
        margin: EdgeInsets.only(top: k == 0 ? 14 : 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: right ? qc.correctSurface : null,
          border: Border.all(
            color: right ? qc.correctBorder : context.cs.outlineVariant,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 13,
              backgroundColor: right
                  ? qc.correct
                  : context.cs.surfaceContainerHighest,
              foregroundColor: right
                  ? context.cs.surface
                  : context.cs.onSurface,
              child: Text(
                'ABCD'[k],
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(q.options[k], style: optionStyle(context))),
            if (right) Icon(Icons.check, color: qc.correct),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Quiz preview'),
      actions: [
        IconButton(
          tooltip: 'Rename quiz',
          onPressed: _rename,
          icon: const Icon(Icons.edit_outlined),
        ),
        const SizedBox(width: 8),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: Page720(
              controller: _scroll,
              children: [
                _header(),
                if (quiz.questions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 20),
                    child: AppCard(
                      child: EmptyState(
                        icon: Icons.description_outlined,
                        title: 'No questions',
                        message: 'Tap "Add Question" to write one yourself.',
                      ),
                    ),
                  )
                else
                  for (var i = 0; i < quiz.questions.length; i++)
                    _card(quiz.questions[i], i),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: context.cs.surfaceContainerLowest,
              border: Border(top: BorderSide(color: context.cs.outlineVariant)),
            ),
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column720(
              child: Row(
                children: [
                  Expanded(
                    child: BigButton(
                      label: 'Add Question',
                      icon: Icons.add,
                      secondary: true,
                      onPressed: _add,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BigButton(
                      label: 'Download',
                      icon: Icons.download_outlined,
                      onPressed: _download,
                    ),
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
