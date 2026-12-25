import 'package:boraq_project/features/dashboard/data/repositories/demo_dashboard_repository.dart';
import 'package:boraq_project/features/dashboard/domain/entities/dashboard_snapshot.dart';
import 'package:boraq_project/features/dashboard/domain/repositories/dashboard_repository.dart';

final designDate = DateTime(2026, 12, 25, 14);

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
