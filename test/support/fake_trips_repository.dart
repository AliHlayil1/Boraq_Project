import 'package:boraq_project/features/trips/data/repositories/demo_trips_repository.dart';
import 'package:boraq_project/features/trips/domain/entities/trip_draft.dart';
import 'package:boraq_project/features/trips/domain/entities/trips_overview.dart';

import 'fake_dashboard_repository.dart';

/// Demo trips at the design's date, with failures that can be switched on.
class TestTripsRepository extends DemoTripsRepository {
  TestTripsRepository() : super(clock: () => designDate);

  var failsToLoad = false;
  var failsToSave = false;
  TripRefusal? refusal;

  @override
  Future<TripsOverview> loadTrips({DateTime? day}) async {
    if (failsToLoad) throw StateError('offline');
    return super.loadTrips(day: day);
  }

  @override
  Future<void> scheduleTrip(TripDraft draft) async {
    if (failsToSave) throw StateError('offline');
    if (refusal case final refusal?) throw TripRefusedException(refusal);
    return super.scheduleTrip(draft);
  }
}
