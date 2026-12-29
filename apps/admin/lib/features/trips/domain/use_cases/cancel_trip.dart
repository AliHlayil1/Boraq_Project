import 'package:boraq_shared/features/trips/domain/entities/trip.dart';

import '../entities/trip_draft.dart';
import '../repositories/trips_repository.dart';

class CancelTrip {
  const CancelTrip(this._repository);

  final TripsRepository _repository;

  Future<void> call(Trip trip) async {
    if (!trip.isEditable) {
      throw const TripRuleException('Only scheduled trips can be cancelled');
    }
    return _repository.cancelTrip(trip.id);
  }
}
