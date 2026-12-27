import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../services/errors.dart';
import '../services/gemini_service.dart';
import '../services/text_extractor.dart';
import '../theme.dart';
import '../validation.dart';
import '../widgets/common.dart';
import 'preview_screen.dart';

class GeneratingScreen extends StatefulWidget {
  const GeneratingScreen({super.key, required this.request});
  final GenRequest request;

  @override
  State<GeneratingScreen> createState() => _GeneratingScreenState();
}

class _GeneratingScreenState extends State<GeneratingScreen> {
  static const _steps = [
    'Reading your document',
    'Extracting the text',
    'Writing questions with AI',
  ];

  int _step = 0;
  GenError? _error;
  bool _slow = false;
  Timer? _slowTimer;

  /// Invalidates results from an earlier attempt.
  int _attempt = 0;

  @override
  void initState() {
    super.initState();
    _run();
  }

  @override
  void dispose() {
    _slowTimer?.cancel();
    super.dispose();
  }

  Future<void> _run() async {
    final attempt = ++_attempt;
    bool stale() => !mounted || attempt != _attempt;
    final r = widget.request;
    setState(() {
      _step = 0;
      _error = null;
      _slow = false;
    });
    _slowTimer?.cancel();
    _slowTimer = Timer(const Duration(seconds: 10), () {
      if (!stale()) setState(() => _slow = true);
    });

    try {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      if (stale()) return;
      setState(() => _step = 1);
      var material = r.extractedText ?? r.pastedText;
      if (material == null) {
        final out = await compute(extractText, (r.fileName!, r.bytes!));
        if (out.error != null) throw GenException(out.error!);
        material = r.extractedText = out.text;
      }
      if (stale()) return;
      setState(() => _step = 2);
      final questions = await GeminiService().generate(
        material: material,
        type: r.type,
        count: r.count,
        difficulty: r.difficulty,
      );
      if (stale()) return;

      final quiz = Quiz(
        title: appState.uniqueTitle(
          r.fileName == null
              ? 'Quiz from pasted text'
              : prettifyName(r.fileName!),
        ),
        type: r.type,
        difficulty: r.difficulty,
        source: r.sourceName,
        created: DateTime.now(),
        questions: questions,
        request: r,
      );
      appState.add(quiz);
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute<void>(builder: (_) => PreviewScreen(quiz: quiz)),
        (route) => route.isFirst,
      );
    } on GenException catch (e) {
      if (!stale()) setState(() => _error = e.error);
    } catch (e) {
      debugPrint('Generation failed: $e');
      if (!stale()) setState(() => _error = GenError.down);
    } finally {
      if (attempt == _attempt) _slowTimer?.cancel();
    }
  }

  IconData _icon(GenError e) => switch (e) {
    GenError.offline => Icons.wifi_off,
    GenError.noText => Icons.document_scanner_outlined,
    GenError.damaged => Icons.report_problem_outlined,
    GenError.notConfigured => Icons.build_outlined,
    GenError.busy => Icons.hourglass_empty,
    GenError.down => Icons.cloud_off_outlined,
    GenError.timeout => Icons.schedule,
    GenError.unreadable => Icons.error_outline,
    GenError.notEnough => Icons.description_outlined,
  };

  List<Widget> _failure(GenError e) {
    final pickAgain = e.file && widget.request.fileName != null;
    // Recoverable errors are amber, permanent ones red.
    final color = e.retry ? context.qc.warn : context.cs.error;
    final bg = e.retry ? context.qc.warnSurface : context.cs.errorContainer;
    return [
      CircleAvatar(
        radius: 56,
        backgroundColor: bg,
        child: Icon(_icon(e), size: 44, color: color),
      ),
      const SizedBox(height: 22),
      Semantics(
        liveRegion: true,
        child: Text(
          'We could not create the quiz',
          style: context.tt.headlineSmall,
          textAlign: TextAlign.center,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        e.message,
        textAlign: TextAlign.center,
        style: context.tt.bodyLarge?.copyWith(
          color: context.cs.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: 26),
      if (e.retry) ...[
        BigButton(label: 'Try again', icon: Icons.refresh, onPressed: _run),
        const SizedBox(height: 12),
      ],
      BigButton(
        label: pickAgain ? 'Choose another file' : 'Go back',
        secondary: e.retry,
        onPressed: () => Navigator.pop(context, pickAgain ? 'pick' : null),
      ),
    ];
  }

  List<Widget> _progress() => [
    SizedBox(
      width: 110,
      height: 110,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              strokeWidth: 8,
              backgroundColor: context.qc.tintBorder,
              semanticsLabel: 'Creating your quiz',
            ),
          ),
          Icon(Icons.auto_awesome, size: 32, color: context.qc.primaryText),
        ],
      ),
    ),
    const SizedBox(height: 22),
    Text(
      'Creating your quiz…',
      style: context.tt.headlineSmall,
      textAlign: TextAlign.center,
    ),
    const SizedBox(height: 8),
    Text(
      'This can take up to a minute for long documents.',
      textAlign: TextAlign.center,
      style: context.tt.bodyLarge?.copyWith(color: context.cs.onSurfaceVariant),
    ),
    const SizedBox(height: 12),
    Chip(
      avatar: const Icon(Icons.description_outlined, size: 16),
      label: Text(widget.request.sourceName),
    ),
    const SizedBox(height: 18),
    AppCard(
      child: Column(
        children: [
          for (var i = 0; i < _steps.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: i < _step
                        ? Icon(
                            Icons.check_circle,
                            color: context.qc.correct,
                            size: 22,
                          )
                        : i == _step
                        ? const CircularProgressIndicator(strokeWidth: 2.5)
                        : Icon(
                            Icons.circle_outlined,
                            color: context.cs.outline,
                            size: 22,
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(_steps[i], style: context.tt.titleSmall),
                  ),
                  Text(
                    i < _step ? 'Done' : (i == _step ? 'Working' : 'Waiting'),
                    style: context.tt.labelSmall?.copyWith(
                      color: context.cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
    if (_slow) ...[
      const SizedBox(height: 14),
      const InfoBanner(
        'Still working. Longer documents take more time. You can leave this screen open.',
      ),
    ],
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Generating quiz')),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: _error == null ? _progress() : _failure(_error!),
            ),
          ),
        ),
      ),
    ),
  );
}
