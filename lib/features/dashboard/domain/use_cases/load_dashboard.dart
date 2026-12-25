import '../entities/dashboard_snapshot.dart';
import '../repositories/dashboard_repository.dart';

class LoadDashboard {
  const LoadDashboard(this._repository);

  final DashboardRepository _repository;

  Future<DashboardSnapshot> call() => _repository.loadDashboard();
}
