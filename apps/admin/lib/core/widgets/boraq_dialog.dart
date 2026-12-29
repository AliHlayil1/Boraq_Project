import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';

/// Scrolling dialog with a title, a close button and a divider under them.
class BoraqDialog extends StatelessWidget {
  const BoraqDialog({
    super.key,
    required this.title,
    required this.onClose,
    required this.children,
    this.badge,
    this.maxWidth = 560,
  });

  final String title;

  /// Shown beside the title.
  final Widget? badge;

  /// Null while closing would interrupt a save.
  final VoidCallback? onClose;
  final double maxWidth;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: BoraqColors.surface,
      insetPadding: const EdgeInsets.all(BoraqSpacing.md),
      shape: const RoundedRectangleBorder(
        borderRadius: BoraqRadius.card,
        side: BorderSide(color: BoraqColors.outlineVariant),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(BoraqSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: BoraqSpacing.md,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 12,
                      runSpacing: BoraqSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          title,
                          style: BoraqText.titleLg.on(BoraqColors.onSurface),
                        ),
                        ?badge,
                      ],
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('close-dialog'),
                    tooltip: 'إغلاق النافذة',
                    onPressed: onClose,
                    icon: const Icon(Icons.close, size: 20),
                    color: BoraqColors.onSurfaceVariant,
                  ),
                ],
              ),
              const Divider(),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}
