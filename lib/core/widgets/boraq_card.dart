import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';

/// White surface with the design system's hairline border and soft shadow.
class BoraqCard extends StatelessWidget {
  const BoraqCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(BoraqSpacing.lg),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: BoraqColors.surface,
        borderRadius: BoraqRadius.card,
        border: Border.all(color: BoraqColors.outlineVariant),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D172B4D),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Title with a supporting line, used at the top of cards and sections.
class BoraqSectionTitle extends StatelessWidget {
  const BoraqSectionTitle({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: BoraqText.titleLg.on(BoraqColors.onSurface),
          ),
        ),
        if (subtitle != null)
          Text(
            subtitle,
            style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
          ),
      ],
    );
  }
}
