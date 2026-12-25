import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/repositories/dashboard_repository.dart';

/// Only the demo app provides one until the figures are real (Stage 8).
final dashboardRepositoryProvider = Provider<DashboardRepository>(
  (ref) => throw UnimplementedError('The dashboard has no real figures yet'),
);
