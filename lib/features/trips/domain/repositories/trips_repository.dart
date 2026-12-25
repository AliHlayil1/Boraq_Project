import '../entities/trip.dart';
import '../entities/trip_draft.dart';
import '../entities/trips_overview.dart';

/// Refused changes are reported as [TripRefusedException].
abstract interface class TripsRepository {
  /// Loads today's trips, and those of [day] when it is another day.
  Future<TripsOverview> loadTrips({DateTime? day});

  Future<void> scheduleTrip(TripDraft draft);

  Future<void> updateTrip(String tripId, TripDraft draft);

  Future<void> cancelTrip(String tripId);

  Future<void> addExpense(String tripId, TripExpense expense);
}
