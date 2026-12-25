import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';

/// Origin and destination joined by an arrow in the direction of travel.
class BoraqRouteLabel extends StatelessWidget {
  const BoraqRouteLabel({
    super.key,
    required this.origin,
    required this.destination,
    this.textStyle = BoraqText.titleMd,
    this.spacing = BoraqSpacing.sm,
  });

  final String origin;
  final String destination;
  final TextStyle textStyle;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final style = textStyle.on(BoraqColors.onSurface);
    return Semantics(
      label: 'من $origin إلى $destination',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: spacing,
        children: [
          Text(origin, style: style),
          // Flutter mirrors this glyph in RTL, so it points at the destination.
          const Icon(
            Icons.arrow_forward,
            key: ValueKey('route-arrow'),
            size: 16,
            color: BoraqColors.secondary,
          ),
          Text(destination, style: style),
        ],
      ),
    );
  }
}
