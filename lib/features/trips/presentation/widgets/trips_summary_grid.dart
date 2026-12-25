import 'package:material_ui/material_ui.dart';

import '../../../../core/formatting/boraq_formatters.dart';
import '../../../../core/theme/boraq_theme.dart';
import '../../../../core/widgets/boraq_card.dart';
import '../../../../core/widgets/boraq_card_grid.dart';
import '../../../../core/widgets/boraq_icon_tile.dart';
import '../../domain/entities/trips_overview.dart';

class TripsSummaryGrid extends StatelessWidget {
  const TripsSummaryGrid({super.key, required this.summary});

  final TripsSummary summary;

  @override
  Widget build(BuildContext context) {
    return BoraqCardGrid(
      columnsFor: (width) => switch (width) {
        >= 940 => 4,
        >= 560 => 2,
        _ => 1,
      },
      children: [
        _SummaryCard(
          title: 'الرحلات المجدولة اليوم',
          value: BoraqFormat.trips(summary.scheduledToday),
          icon: Icons.event_note_outlined,
          iconBackground: BoraqColors.primaryContainer,
          iconColor: BoraqColors.primary,
        ),
        _SummaryCard(
          title: 'رحلات في الطريق حالياً',
          value: BoraqFormat.trips(summary.enRoute),
          icon: Icons.directions_bus_outlined,
          iconBackground: BoraqColors.accentContainer,
          iconColor: BoraqColors.onAccentContainer,
        ),
        _SummaryCard(
          title: 'المسارات الداخلية النشطة',
          value: BoraqFormat.routes(summary.activeRoutes),
          icon: Icons.alt_route_outlined,
          iconBackground: BoraqColors.secondaryContainer,
          iconColor: BoraqColors.onSecondaryContainer,
        ),
        _SummaryCard(
          title: 'متوسط نسبة الإشغال',
          value: '${summary.occupancyPercent}%',
          icon: Icons.airline_seat_recline_normal_outlined,
          iconBackground: BoraqColors.successContainer,
          iconColor: BoraqColors.onSuccessContainer,
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
  });

  final String title;
  final String value;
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
