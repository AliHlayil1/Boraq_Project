import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_card_grid.dart';
import 'package:boraq_shared/core/widgets/boraq_fact.dart';
import 'package:boraq_shared/core/widgets/boraq_route_label.dart';

import '../../domain/entities/dashboard_snapshot.dart';

class UpcomingTripsSection extends StatelessWidget {
  const UpcomingTripsSection({
    super.key,
    required this.trips,
    required this.onViewAll,
  });

  final List<UpcomingTrip> trips;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.md,
      children: [
        Row(
          children: [
            const Expanded(
              child: BoraqSectionTitle(
                title: 'الرحلات القادمة',
                subtitle: 'أقرب الرحلات المجدولة انطلاقاً',
              ),
            ),
            TextButton(
              onPressed: onViewAll,
              child: const Text('جدول الرحلات الكامل'),
            ),
          ],
        ),
        if (trips.isEmpty)
          BoraqCard(
            child: Text(
              'لا توجد رحلات قادمة حالياً',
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
            children: [for (final trip in trips) _TripCard(trip: trip)],
          ),
      ],
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({required this.trip});

  final UpcomingTrip trip;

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
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: BoraqRouteLabel(
                    origin: trip.trip.origin,
                    destination: trip.trip.destination,
                  ),
                ),
              ),
              Text(
                BoraqFormat.ltr(trip.trip.reference),
                style: BoraqText.monoMd.on(BoraqColors.onSurfaceVariant),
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
                  label: 'موعد الانطلاق',
                  value: BoraqFormat.dateAndTime(trip.trip.departureAt),
                  style: BoraqText.labelLg.on(BoraqColors.onSurface),
                ),
              ),
              Expanded(
                child: BoraqFact(
                  label: 'رقم الحافلة',
                  value: trip.busPlate,
                  style: BoraqText.labelMd.on(BoraqColors.primary),
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: BoraqSpacing.sm,
            children: [
              Expanded(
                child: BoraqFact(
                  label: 'السائق',
                  value: trip.driver,
                  style: BoraqText.bodySm.on(BoraqColors.onSurface),
                ),
              ),
              Expanded(
                child: BoraqFact(
                  label: 'المقاعد المتاحة',
                  value: BoraqFormat.seats(trip.availableSeats),
                  style: BoraqText.labelMd.on(
                    trip.availableSeats == 0
                        ? BoraqColors.error
                        : BoraqColors.success,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
