import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/data/reload_after_change.dart';

import '../data/assistant_repository_provider.dart';
import '../domain/assigned_trip.dart';

final assignedTripsProvider =
    AsyncNotifierProvider.autoDispose<AssignedTripsController, AssignedTrips>(
      AssignedTripsController.new,
    );

class AssignedTripsController extends AsyncNotifier<AssignedTrips>
    with ReloadAfterChange<AssignedTrips> {
  @override
  Future<AssignedTrips> build() =>
      ref.watch(assistantRepositoryProvider).loadTrips();

  Future<void> start(String tripId) =>
      change(() => ref.read(assistantRepositoryProvider).startTrip(tripId));

  Future<void> end(String tripId) =>
      change(() => ref.read(assistantRepositoryProvider).endTrip(tripId));
}

/// The confirmed passengers of a trip, by seat.
final tripPassengersProvider = FutureProvider.autoDispose
    .family<List<TripPassenger>, String>(
      (ref, tripId) =>
          ref.watch(assistantRepositoryProvider).loadPassengers(tripId),
    );

/// Loads the trips and any shown passengers again.
Future<void> refreshTrips(WidgetRef ref) {
  ref.invalidate(tripPassengersProvider);
  return ref.read(assignedTripsProvider.notifier).reload();
}
