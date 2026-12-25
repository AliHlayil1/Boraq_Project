import 'package:boraq_project/features/trips/data/repositories/demo_trips_repository.dart';
import 'package:boraq_project/features/trips/domain/entities/trip.dart';
import 'package:boraq_project/features/trips/domain/entities/trip_draft.dart';
import 'package:boraq_project/features/trips/domain/entities/trips_overview.dart';

import 'fake_dashboard_repository.dart';

/// Demo trips at the design's date, with failures that can be switched on.
class TestTripsRepository extends DemoTripsRepository {
  TestTripsRepository() : super(clock: () => designDate);

  var failsToLoad = false;
  var failsToSave = false;

  @override
  Future<TripsOverview> loadTrips() async {
    if (failsToLoad) throw StateError('offline');
    return super.loadTrips();
  }

  @override
  Future<Trip> scheduleTrip(TripDraft draft) async {
    if (failsToSave) throw StateError('offline');
    return super.scheduleTrip(draft);
  }
}
