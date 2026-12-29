import '../entities/trips_overview.dart';
import '../repositories/trips_repository.dart';

class LoadTrips {
  const LoadTrips(this._repository);

  final TripsRepository _repository;

  Future<TripsOverview> call({DateTime? day}) =>
      _repository.loadTrips(day: day);
}
