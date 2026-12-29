import 'package:boraq_shared/features/trips/domain/entities/trip.dart';

import '../entities/trip_draft.dart';
import '../repositories/trips_repository.dart';

class AddTripExpense {
  const AddTripExpense(this._repository);

  final TripsRepository _repository;

  Future<void> call(Trip trip, TripExpense expense) async {
    if (!expense.isValid) {
      throw const TripRuleException(
        'An expense needs a type, a description and a positive amount',
      );
    }
    return _repository.addExpense(trip.id, expense);
  }
}
