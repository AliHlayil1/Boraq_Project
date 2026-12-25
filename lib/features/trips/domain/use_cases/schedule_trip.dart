import '../entities/trip.dart';
import '../entities/trip_draft.dart';
import '../repositories/trips_repository.dart';

class ScheduleTrip {
  const ScheduleTrip(this._repository);

  final TripsRepository _repository;

  Future<Trip> call(TripDraft draft) async {
    if (draft.issues.isNotEmpty) {
      throw TripRuleException('Invalid trip: ${draft.issues}');
    }
    return _repository.scheduleTrip(draft);
  }
}
