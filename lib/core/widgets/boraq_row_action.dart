import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';

/// Small icon button in a table row.
class BoraqRowAction extends StatelessWidget {
  const BoraqRowAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: 18),
      style: IconButton.styleFrom(
        fixedSize: const Size.square(32),
        minimumSize: const Size.square(32),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: BoraqColors.onSurfaceVariant,
        shape: const RoundedRectangleBorder(borderRadius: BoraqRadius.control),
      ),
    );
  }
}
