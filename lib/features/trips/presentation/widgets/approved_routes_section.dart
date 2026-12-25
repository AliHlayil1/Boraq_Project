import 'package:material_ui/material_ui.dart';

import '../../../../core/formatting/boraq_formatters.dart';
import '../../../../core/theme/boraq_theme.dart';
import '../../../../core/widgets/boraq_badge.dart';
import '../../../../core/widgets/boraq_card.dart';
import '../../../../core/widgets/boraq_card_grid.dart';
import '../../../../core/widgets/boraq_fact.dart';
import '../../domain/entities/trips_overview.dart';

class ApprovedRoutesSection extends StatelessWidget {
  const ApprovedRoutesSection({super.key, required this.routes});

  final List<TripRoute> routes;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.md,
      children: [
        const BoraqSectionTitle(
          title: 'المسارات الداخلية المعتمدة',
          subtitle: 'قوالب المسارات والتسعيرة القياسية بين المحافظات السورية',
        ),
        if (routes.isEmpty)
          BoraqCard(
            child: Text(
              'لا توجد مسارات معتمدة حالياً',
              textAlign: TextAlign.center,
              style: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
            ),
          )
        else
          BoraqCardGrid(
            columnsFor: (width) => switch (width) {
              >= 940 => 4,
              >= 560 => 2,
              _ => 1,
            },
            children: [for (final route in routes) _RouteCard(route: route)],
          ),
      ],
    );
  }
}

class _RouteCard extends StatelessWidget {
  const _RouteCard({required this.route});

  final TripRoute route;

  @override
  Widget build(BuildContext context) {
    return BoraqCard(
      padding: const EdgeInsets.all(BoraqSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: BoraqSpacing.sm,
            children: [
              Expanded(
                // The fixed height keeps FittedBox from inflating the card.
                child: SizedBox(
                  height: 24,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      '${route.origin} – ${route.destination}',
                      style: BoraqText.titleMd.on(BoraqColors.onSurface),
                    ),
                  ),
                ),
              ),
              BoraqBadge(
                label: '${BoraqFormat.trips(route.tripsPerDay)}/يوم',
                tone: BoraqTone.info,
              ),
            ],
          ),
          const Divider(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: BoraqSpacing.sm,
            children: [
              Expanded(
                child: BoraqFact(
                  label: 'المسافة / المدة',
                  value:
                      '${BoraqFormat.distance(route.distanceKm)}'
                      ' • ${BoraqFormat.duration(route.duration)}',
                  style: BoraqText.labelMd.on(BoraqColors.onSurface),
                ),
              ),
              Expanded(
                child: BoraqFact(
                  label: 'التسعيرة القياسية',
                  value: BoraqFormat.syp(route.priceSyp),
                  style: BoraqText.labelMd.on(BoraqColors.primary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
