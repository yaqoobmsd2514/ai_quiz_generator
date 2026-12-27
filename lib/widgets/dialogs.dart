import 'package:material_ui/material_ui.dart';

import '../theme.dart';

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
  bool destructive = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: c.cs.surfaceContainerLowest,
      title: Text(title, style: c.tt.titleLarge),
      content: Text(
        body,
        style: c.tt.bodyLarge?.copyWith(color: c.cs.onSurfaceVariant),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: c.qc.errorFill,
                  foregroundColor: Colors.white,
                )
              : null,
          onPressed: () => Navigator.pop(c, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok ?? false;
}

Future<String?> renameDialog(BuildContext context, String current) =>
    showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(current),
    );

class _RenameDialog extends StatefulWidget {
  const _RenameDialog(this.current);
  final String current;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _c = TextEditingController(text: widget.current)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.current.length,
    );
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _save() {
    final v = _c.text.trim();
    if (v.isEmpty) {
      setState(() => _error = 'This field cannot be empty.');
    } else {
      Navigator.pop(context, v);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: context.cs.surfaceContainerLowest,
    title: Text('Rename quiz', style: context.tt.titleLarge),
    content: TextField(
      controller: _c,
      autofocus: true,
      maxLength: 120,
      onSubmitted: (_) => _save(),
      decoration: InputDecoration(
        labelText: 'Quiz title',
        errorText: _error,
        counterText: '',
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _save, child: const Text('Save')),
    ],
  );
}

/// Bottom sheet on phones, centred dialog from 600 px wide.
Future<T?> showSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  if (MediaQuery.sizeOf(context).width >= 600) {
    return showDialog<T>(
      context: context,
      builder: (c) => Dialog(
        backgroundColor: c.cs.surfaceContainerLowest,
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: builder(c),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.cs.surfaceContainerLowest,
    builder: (c) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
      child: SafeArea(top: false, child: builder(c)),
    ),
  );
}

class SheetFrame extends StatelessWidget {
  const SheetFrame({
    super.key,
    required this.title,
    required this.body,
    required this.footer,
  });
  final String title;
  final Widget body, footer;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
        child: Row(
          children: [
            Expanded(child: Text(title, style: context.tt.headlineSmall)),
            IconButton(
              onPressed: () => Navigator.pop(context),
              tooltip: 'Close',
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
      Flexible(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: body,
        ),
      ),
      Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 20), child: footer),
    ],
  );
}
