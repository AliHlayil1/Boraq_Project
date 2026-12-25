import 'package:flutter/widgets.dart';

import 'app/boraq_app.dart';
import 'features/auth/data/repositories/demo_auth_repository.dart';
import 'features/buses/data/repositories/demo_buses_repository.dart';
import 'features/dashboard/data/repositories/demo_dashboard_repository.dart';
import 'features/trips/data/repositories/demo_trips_repository.dart';

/// The app on sample data, without a server:
/// `flutter run -d chrome -t lib/main_demo.dart`.
void main() {
  runApp(
    BoraqApp(
      authRepository: DemoAuthRepository(),
      dashboardRepository: DemoDashboardRepository(),
      tripsRepository: DemoTripsRepository(),
      busesRepository: DemoBusesRepository(),
    ),
  );
}
