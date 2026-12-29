import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_summary_grid.dart';
import 'package:boraq_shared/features/trips/domain/entities/trips_overview.dart';

class TripsSummaryGrid extends StatelessWidget {
  const TripsSummaryGrid({super.key, required this.summary});

  final TripsSummary summary;

  @override
  Widget build(BuildContext context) {
    return BoraqSummaryGrid(
      cards: [
        BoraqSummaryCard(
          title: 'رحلات اليوم',
          value: BoraqFormat.trips(summary.tripCount),
          icon: Icons.event_note_outlined,
          iconBackground: BoraqColors.primaryContainer,
          iconColor: BoraqColors.primary,
        ),
        BoraqSummaryCard(
          title: 'رحلات جارية الآن',
          value: BoraqFormat.trips(summary.ongoing),
          icon: Icons.directions_bus_outlined,
          iconBackground: BoraqColors.accentContainer,
          iconColor: BoraqColors.onAccentContainer,
        ),
        BoraqSummaryCard(
          title: 'رحلات اكتملت اليوم',
          value: BoraqFormat.trips(summary.completed),
          icon: Icons.task_alt_outlined,
          iconBackground: BoraqColors.secondaryContainer,
          iconColor: BoraqColors.onSecondaryContainer,
        ),
        BoraqSummaryCard(
          title: 'نسبة الإشغال اليوم',
          value: '${summary.occupancyPercent}%',
          icon: Icons.airline_seat_recline_normal_outlined,
          iconBackground: BoraqColors.successContainer,
          iconColor: BoraqColors.onSuccessContainer,
        ),
      ],
    );
  }
}
