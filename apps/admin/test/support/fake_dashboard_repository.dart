import 'package:boraq_project/features/dashboard/data/repositories/demo_dashboard_repository.dart';
import 'package:boraq_project/features/dashboard/domain/entities/dashboard_snapshot.dart';
import 'package:boraq_project/features/dashboard/domain/repositories/dashboard_repository.dart';

import 'package:boraq_test_support/design_date.dart';

export 'package:boraq_test_support/design_date.dart';

DemoDashboardRepository designRepository() =>
    DemoDashboardRepository(clock: () => designDate);

/// Fails the first [failures] loads, then serves the demo snapshot.
class FlakyDashboardRepository implements DashboardRepository {
  FlakyDashboardRepository({this.failures = 1});

  int failures;

  @override
  Future<DashboardSnapshot> loadDashboard() async {
    if (failures > 0) {
      failures--;
      throw StateError('offline');
    }
    return designRepository().loadDashboard();
  }
}
