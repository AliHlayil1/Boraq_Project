import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_mobile_page.dart';

import 'assistant_providers.dart';
import 'widgets/passenger_tile.dart';
import 'widgets/passengers_card.dart';

/// Everyone with a confirmed booking on a trip. Boarding is confirmed only by
/// scanning the ticket.
class TripPassengersScreen extends ConsumerWidget {
  const TripPassengersScreen({super.key, required this.tripId});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = ref.watch(assignedTripsProvider).value?.byId(tripId);
    final passengers = ref.watch(tripPassengersProvider(tripId));
    final loaded = passengers.hasError ? null : passengers.value;
    return BoraqMobilePage(
      title: 'ركاب الرحلة',
      subtitle: trip == null
          ? null
          : '${BoraqFormat.ltr(trip.reference)} • '
                '${trip.origin} ← ${trip.destination}',
      badge: loaded == null ? null : BoardedBadge(passengers: loaded),
      onRefresh: () => refreshTrips(ref),
      bottom: trip != null && trip.acceptsPassengers
          ? ScanButton(tripId: tripId)
          : null,
      children: loaded != null && loaded.isNotEmpty
          ? [
              for (final passenger in loaded)
                PassengerTile(
                  key: ValueKey('passenger-${passenger.id}'),
                  passenger: passenger,
                ),
            ]
          : [
              BoraqAsyncView(
                value: passengers,
                onRetry: () => ref.invalidate(tripPassengersProvider(tripId)),
                builder: (_) => const BoraqEmptyState(
                  icon: Icons.groups_outlined,
                  title: 'لا يوجد ركاب بعد',
                  message: 'يظهر هنا ركاب الحجوزات المؤكدة.',
                ),
              ),
            ],
    );
  }
}
