import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';

/// Tinted square holding a metric card's icon.
class BoraqIconTile extends StatelessWidget {
  const BoraqIconTile({
    super.key,
    required this.icon,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BoraqRadius.control,
      ),
      child: Icon(icon, size: 22, color: foreground),
    );
  }
}
