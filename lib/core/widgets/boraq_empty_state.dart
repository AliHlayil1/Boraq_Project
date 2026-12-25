import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';

/// Shown in place of a list that has nothing to display.
class BoraqEmptyState extends StatelessWidget {
  const BoraqEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
      child: Column(
        spacing: BoraqSpacing.sm,
        children: [
          Icon(icon, size: 32, color: BoraqColors.onSurfaceVariant),
          Text(
            title,
            textAlign: TextAlign.center,
            style: BoraqText.titleMd.on(BoraqColors.onSurface),
          ),
          Text(
            message,
            textAlign: TextAlign.center,
            style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
