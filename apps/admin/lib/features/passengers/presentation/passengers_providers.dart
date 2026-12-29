import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/navigation/admin_destination.dart';
import 'package:boraq_shared/core/navigation/search_query.dart';

import '../data/passengers_repository_provider.dart';
import '../domain/entities/trip_passenger.dart';

/// What the table shows. Null means today, every trip and either status.
typedef PassengersFilter = ({
  DateTime? day,
  String? tripId,
  BoardingStatus? boarding,
});

final passengersFilterProvider =
    NotifierProvider.autoDispose<PassengersFilterController, PassengersFilter>(
      PassengersFilterController.new,
    );

class PassengersFilterController extends Notifier<PassengersFilter> {
  @override
  PassengersFilter build() => (day: null, tripId: null, boarding: null);

  /// Trips belong to one day, so the chosen trip is dropped.
  void showDay(DateTime day) =>
      state = (day: day, tripId: null, boarding: state.boarding);

  void showTrip(String? tripId) =>
      state = (day: state.day, tripId: tripId, boarding: state.boarding);

  void showBoarding(BoardingStatus? boarding) =>
      state = (day: state.day, tripId: state.tripId, boarding: boarding);
}

/// Loads the chosen day, again whenever another one is chosen.
final passengersProvider = FutureProvider.autoDispose<PassengersOverview>(
  (ref) => ref
      .watch(passengersRepositoryProvider)
      .loadPassengers(
        day: ref.watch(passengersFilterProvider.select((it) => it.day)),
      ),
);

/// The passengers of the chosen trip, or of the whole day.
final chosenTripPassengersProvider = Provider.autoDispose<List<TripPassenger>>((
  ref,
) {
  final passengers =
      ref.watch(passengersProvider).value?.passengers ??
      const <TripPassenger>[];
  final tripId = ref.watch(
    passengersFilterProvider.select((filter) => filter.tripId),
  );
  return [
    for (final entry in passengers)
      if (tripId == null || entry.trip.id == tripId) entry,
  ];
});

/// Those also left by the boarding filter and the search.
final visiblePassengersProvider = Provider.autoDispose<List<TripPassenger>>((
  ref,
) {
  final boarding = ref.watch(
    passengersFilterProvider.select((filter) => filter.boarding),
  );
  final query = ref.watch(searchQueryProvider(AdminDestination.passengers));
  return [
    for (final entry in ref.watch(chosenTripPassengersProvider))
      if ((boarding == null || entry.boarding == boarding) &&
          entry.matches(query))
        entry,
  ];
});
