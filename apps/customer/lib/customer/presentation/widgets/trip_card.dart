import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_badge.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';

import '../../domain/customer_trip.dart';
import '../customer_router.dart';

/// Departure and arrival, joined by the bus on its way.
class TripTimes extends StatelessWidget {
  const TripTimes({super.key, required this.trip});

  final CustomerTrip trip;

  @override
  Widget build(BuildContext context) {
    final departure = trip.trip.departureAt;
    final arrival = trip.arrivalAt;
    final days = DateTime.utc(arrival.year, arrival.month, arrival.day)
        .difference(
          DateTime.utc(departure.year, departure.month, departure.day),
        )
        .inDays;
    return Row(
      children: [
        Expanded(
          child: _End(time: departure, city: trip.trip.origin),
        ),
        const ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              _Line(),
              Icon(
                Icons.directions_bus_outlined,
                size: 20,
                color: BoraqColors.primary,
              ),
              _Line(),
            ],
          ),
        ),
        Expanded(
          child: _End(
            time: arrival,
            city: trip.trip.destination,
            daysLater: days,
            isArrival: true,
          ),
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 24,
    child: Divider(color: BoraqColors.outlineVariant),
  );
}

class _End extends StatelessWidget {
  const _End({
    required this.time,
    required this.city,
    this.daysLater = 0,
    this.isArrival = false,
  });

  final DateTime time;
  final String city;
  final int daysLater;
  final bool isArrival;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          '${isArrival ? 'الوصول المتوقع' : 'الانطلاق'} '
          '${BoraqFormat.time(time)} $city',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: isArrival
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Text(
            BoraqFormat.time(time),
            style: BoraqText.headlineMd.on(BoraqColors.onSurface),
          ),
          Text(
            city,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
          ),
          if (daysLater > 0)
            Text(
              daysLater == 1 ? 'اليوم التالي' : 'بعد $daysLater أيام',
              style: BoraqText.bodySm.on(BoraqColors.warning),
            ),
        ],
      ),
    );
  }
}

class FreeSeatsBadge extends StatelessWidget {
  const FreeSeatsBadge({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => BoraqBadge(
    label: count == 0 ? 'مكتملة' : 'متاح: ${BoraqFormat.seats(count)}',
    tone: switch (count) {
      0 => BoraqTone.error,
      < 5 => BoraqTone.warning,
      _ => BoraqTone.success,
    },
  );
}

/// A trip on offer; pressing it opens its details.
class TripCard extends StatelessWidget {
  const TripCard({super.key, required this.trip, this.showsDate = false});

  final CustomerTrip trip;
  final bool showsDate;

  @override
  Widget build(BuildContext context) {
    final muted = BoraqText.bodySm.on(BoraqColors.onSurfaceVariant);
    return TappableCard(
      key: ValueKey('trip-${trip.id}'),
      onTap: () => context.push(CustomerPaths.trip(trip.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: BoraqSpacing.sm,
            children: [
              Expanded(
                child: Text(
                  trip.companyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BoraqText.labelLg.on(BoraqColors.onSurface),
                ),
              ),
              FreeSeatsBadge(count: trip.seats.freeCount),
            ],
          ),
          if (showsDate)
            Text(BoraqFormat.longDate(trip.trip.departureAt), style: muted),
          TripTimes(trip: trip),
          const Divider(),
          Row(
            spacing: BoraqSpacing.sm,
            children: [
              Expanded(
                child: Text(
                  trip.busName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: muted,
                ),
              ),
              Text(
                BoraqFormat.syp(trip.priceSyp),
                style: BoraqText.titleMd.on(BoraqColors.primary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A card that is one large button.
class TappableCard extends StatelessWidget {
  const TappableCard({super.key, required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BoraqCard(
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BoraqRadius.card,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(BoraqSpacing.md),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Label and value on one line, as in summaries.
class FactLine extends StatelessWidget {
  const FactLine({
    super.key,
    required this.label,
    required this.value,
    this.isStrong = false,
  });

  final String label;
  final String value;
  final bool isStrong;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: BoraqSpacing.md,
      children: [
        Text(label, style: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant)),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: (isStrong ? BoraqText.titleMd : BoraqText.labelLg).on(
              isStrong ? BoraqColors.primary : BoraqColors.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
