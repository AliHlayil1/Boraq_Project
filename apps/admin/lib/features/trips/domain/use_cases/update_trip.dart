import 'package:boraq_shared/features/trips/domain/entities/trip.dart';

import '../entities/trip_draft.dart';
import '../repositories/trips_repository.dart';

class UpdateTrip {
  const UpdateTrip(this._repository);

  final TripsRepository _repository;

  Future<void> call(Trip trip, TripDraft draft) async {
    if (!trip.isEditable) {
      throw const TripRuleException('Only scheduled trips can be edited');
    }
    if (draft.bus.id != trip.bus.id || draft.driver.id != trip.driver.id) {
      throw const TripRuleException(
        'The bus and driver cannot change after assignment',
      );
    }
    if (trip.hasBookings &&
        (draft.origin != trip.origin ||
            draft.destination != trip.destination)) {
      throw const TripRuleException(
        'The cities cannot change once seats are booked',
      );
    }
    if (draft.issues.isNotEmpty) {
      throw TripRuleException('Invalid trip: ${draft.issues}');
    }
    return _repository.updateTrip(trip.id, draft);
  }
}
