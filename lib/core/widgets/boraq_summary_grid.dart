import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';
import 'boraq_card.dart';
import 'boraq_card_grid.dart';
import 'boraq_icon_tile.dart';

/// Up to four headline figures above a list.
class BoraqSummaryGrid extends StatelessWidget {
  const BoraqSummaryGrid({super.key, required this.cards});

  final List<BoraqSummaryCard> cards;

  @override
  Widget build(BuildContext context) {
    return BoraqCardGrid(
      columnsFor: (width) => switch (width) {
        >= 940 => 4,
        >= 560 => 2,
        _ => 1,
      },
      children: cards,
    );
  }
}

class BoraqSummaryCard extends StatelessWidget {
  const BoraqSummaryCard({
    super.key,
    required this.title,
    required this.value,
    this.detail,
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
  });

  final String title;
  final String value;

  /// A quieter line under the figure.
  final String? detail;
  final IconData icon;
  final Color iconBackground;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return BoraqCard(
      padding: const EdgeInsets.all(BoraqSpacing.md),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: BoraqSpacing.xs,
              children: [
                Text(
                  title,
                  style: BoraqText.labelMd.on(BoraqColors.onSurfaceVariant),
                ),
                Text(
                  value,
                  style: BoraqText.headlineLg.on(BoraqColors.onSurface),
                ),
                if (detail case final detail?)
                  Text(
                    detail,
                    style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          BoraqIconTile(
            icon: icon,
            background: iconBackground,
            foreground: iconColor,
          ),
        ],
      ),
    );
  }
}
