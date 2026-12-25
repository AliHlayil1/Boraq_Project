import '../entities/trip.dart';
import '../entities/trip_draft.dart';
import '../entities/trips_overview.dart';

abstract interface class TripsRepository {
  Future<TripsOverview> loadTrips();

  Future<Trip> scheduleTrip(TripDraft draft);

  Future<Trip> updateTrip(String reference, TripDraft draft);

  Future<void> cancelTrip(String reference);

  Future<Trip> addExpense(String reference, TripExpense expense);
}
