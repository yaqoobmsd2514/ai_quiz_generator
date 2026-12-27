import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../theme.dart';

/// One centred column, at most 720 wide, with 20 px side margins.
class Column720 extends StatelessWidget {
  const Column720({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
  });
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: Padding(
        padding: padding,
        child: SizedBox(width: double.infinity, child: child),
      ),
    ),
  );
}

/// Scrolling page body used by most screens.
class Page720 extends StatelessWidget {
  const Page720({super.key, required this.children, this.controller});
  final List<Widget> children;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    controller: controller,
    padding: const EdgeInsets.only(top: 8, bottom: 28),
    child: Column720(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
  });
  final Widget child;
  final EdgeInsets padding;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: color ?? context.cs.surfaceContainerLowest,
      border: Border.all(color: context.cs.outlineVariant),
      borderRadius: BorderRadius.circular(18),
    ),
    child: child,
  );
}

class ErrorText extends StatelessWidget {
  const ErrorText(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: 16, color: context.cs.error),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              message,
              style: context.tt.bodyMedium?.copyWith(color: context.cs.error),
            ),
          ),
        ],
      ),
    ),
  );
}

enum BannerKind { info, error }

class InfoBanner extends StatelessWidget {
  const InfoBanner(
    this.message, {
    super.key,
    this.kind = BannerKind.info,
    this.icon = Icons.info_outline,
  });
  final String message;
  final BannerKind kind;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final error = kind == BannerKind.error;
    final bg = error ? context.cs.errorContainer : context.cs.primaryContainer;
    final fg = error
        ? context.cs.onErrorContainer
        : context.cs.onPrimaryContainer;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: context.tt.bodyMedium?.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });
  final IconData icon;
  final String title, message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 20),
    child: Column(
      children: [
        CircleAvatar(
          radius: 34,
          backgroundColor: context.cs.primaryContainer,
          child: Icon(icon, size: 34, color: context.qc.primaryText),
        ),
        const SizedBox(height: 14),
        Text(title, style: context.tt.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Text(
          message,
          style: context.tt.bodyLarge?.copyWith(
            color: context.cs.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
        if (action != null)
          Padding(padding: const EdgeInsets.only(top: 16), child: action),
      ],
    ),
  );
}

enum ToastKind { info, ok, error }

/// Errors use the error colour and an icon, never colour alone.
void showToast(
  BuildContext context,
  String message, {
  ToastKind kind = ToastKind.info,
  String? actionLabel,
  VoidCallback? onAction,
  double bottom = 16,
}) {
  final cs = context.cs;
  final qc = context.qc;
  final fg = kind == ToastKind.error ? Colors.white : cs.onInverseSurface;
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      margin: EdgeInsets.fromLTRB(16, 0, 16, bottom),
      backgroundColor: kind == ToastKind.error
          ? qc.errorFill
          : cs.inverseSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      duration: Duration(milliseconds: actionLabel == null ? 3400 : 6000),
      persist: false,
      content: Row(
        children: [
          if (kind != ToastKind.info) ...[
            Icon(
              kind == ToastKind.ok ? Icons.check : Icons.error_outline,
              color: fg,
              size: 20,
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontFamily: uiFont, color: fg, fontSize: 13.5),
            ),
          ),
        ],
      ),
      action: actionLabel == null
          ? null
          : SnackBarAction(
              label: actionLabel,
              textColor: fg,
              onPressed: onAction ?? () {},
            ),
    ),
  );
}

/// Full width button that can show a spinner in place of its icon.
class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.loading = false,
    this.secondary = false,
  });
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool loading, secondary;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (loading)
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: secondary ? context.qc.primaryText : context.cs.onPrimary,
            ),
          )
        else if (icon != null)
          Icon(icon, size: 20),
        if (loading || icon != null) const SizedBox(width: 8),
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
    final VoidCallback? tap = loading ? () {} : onPressed;
    return SizedBox(
      width: double.infinity,
      child: secondary
          ? OutlinedButton(onPressed: tap, child: child)
          : FilledButton(onPressed: tap, child: child),
    );
  }
}

IconData typeIcon(QuizType t) => switch (t) {
  QuizType.mcq => Icons.checklist,
  QuizType.short => Icons.short_text,
  QuizType.long => Icons.notes,
};

class QuizRow extends StatelessWidget {
  const QuizRow({
    super.key,
    required this.quiz,
    required this.onOpen,
    this.onDelete,
  });
  final Quiz quiz;
  final VoidCallback onOpen;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final muted = context.cs.onSurfaceVariant;
    return InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: context.cs.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(typeIcon(quiz.type), color: context.qc.primaryText),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    quiz.title,
                    style: context.tt.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${quiz.type.label} · ${plural(quiz.questions.length, 'question')} · ${formatDate(quiz.created)}',
                    style: context.tt.bodyMedium?.copyWith(color: muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Row(
                    children: [
                      Icon(Icons.description_outlined, size: 13, color: muted),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          quiz.source,
                          style: context.tt.labelSmall?.copyWith(color: muted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (onDelete == null)
              Icon(Icons.chevron_right, color: muted)
            else
              IconButton(
                onPressed: onDelete,
                tooltip: 'Delete ${quiz.title}',
                icon: Icon(Icons.delete_outline, color: context.cs.error),
              ),
          ],
        ),
      ),
    );
  }
}

class QuizList extends StatelessWidget {
  const QuizList({super.key, required this.rows});
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Material(
    color: context.cs.surfaceContainerLowest,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: context.cs.outlineVariant),
    ),
    child: Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) Divider(height: 1, color: context.cs.outlineVariant),
          rows[i],
        ],
      ],
    ),
  );
}

/// The app icon, drawn in code.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 96});
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'AI Quiz Generator app icon',
    child: ClipRRect(
      borderRadius: BorderRadius.circular(size * 22 / 96),
      child: Image.asset('assets/icon/app_icon.png', width: size, height: size),
    ),
  );
}
