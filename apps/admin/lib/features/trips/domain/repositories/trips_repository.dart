import 'package:boraq_shared/features/trips/domain/entities/trip.dart';

import '../entities/trip_draft.dart';

import 'package:boraq_shared/features/trips/domain/entities/trips_overview.dart';

/// Refused changes are reported as [TripRefusedException].
abstract interface class TripsRepository {
  /// Loads every trip, or only those of [day] and today when it is given.
  Future<TripsOverview> loadTrips({DateTime? day});

  Future<void> scheduleTrip(TripDraft draft);

  Future<void> updateTrip(String tripId, TripDraft draft);

  Future<void> cancelTrip(String tripId);

  Future<void> addExpense(String tripId, TripExpense expense);
}
