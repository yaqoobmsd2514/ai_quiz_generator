import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../services/export_docx.dart';
import '../services/export_pdf.dart';
import '../theme.dart';
import 'common.dart';
import 'dialogs.dart';

enum DownloadResult { saved, failed, cancelled }

/// Returns the format name with the result, or null when the sheet is closed.
Future<(DownloadResult, String)?> showDownloadSheet(
  BuildContext context,
  Quiz quiz,
) => showSheet<(DownloadResult, String)>(
  context,
  builder: (_) => _DownloadSheet(quiz),
);

class _DownloadSheet extends StatefulWidget {
  const _DownloadSheet(this.quiz);
  final Quiz quiz;

  @override
  State<_DownloadSheet> createState() => _DownloadSheetState();
}

class _DownloadSheetState extends State<_DownloadSheet> {
  bool _answers = false;
  String? _busy;

  Future<void> _save(String ext) async {
    if (_busy != null) return;
    setState(() => _busy = ext);
    var result = DownloadResult.saved;
    try {
      final bytes = ext == 'pdf'
          ? await buildPdf(widget.quiz, answers: _answers)
          : buildDocx(widget.quiz, answers: _answers);
      var name = widget.quiz.title
          .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), ' ')
          .trim();
      if (name.length > 80) name = name.substring(0, 80).trim();
      if (name.isEmpty) name = 'Quiz';
      final path = await FilePicker.saveFile(
        fileName: '$name${_answers ? ' - answer key' : ''}.$ext',
        bytes: bytes,
      );
      // The web has no path: the browser downloads the file.
      if (path == null && !kIsWeb) result = DownloadResult.cancelled;
    } catch (e) {
      debugPrint('Export failed: $e');
      result = DownloadResult.failed;
    }
    if (mounted) Navigator.pop(context, (result, ext.toUpperCase()));
  }

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: 'Download quiz',
    body: AppCard(
      color: context.cs.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Material(
        type: MaterialType.transparency,
        child: SwitchListTile(
          title: Text('Include answers', style: context.tt.titleSmall),
          subtitle: Text(
            'Off = blank answer lines for students',
            style: context.tt.bodyMedium,
          ),
          value: _answers,
          onChanged: _busy == null ? (v) => setState(() => _answers = v) : null,
        ),
      ),
    ),
    footer: Column(
      children: [
        BigButton(
          label: _busy == 'pdf' ? 'Preparing PDF…' : 'Download PDF',
          icon: Icons.picture_as_pdf_outlined,
          loading: _busy == 'pdf',
          onPressed: _busy == null ? () => _save('pdf') : null,
        ),
        const SizedBox(height: 10),
        BigButton(
          label: _busy == 'docx' ? 'Preparing DOCX…' : 'Download DOCX',
          icon: Icons.description_outlined,
          secondary: true,
          loading: _busy == 'docx',
          onPressed: _busy == null ? () => _save('docx') : null,
        ),
      ],
    ),
  );
}
