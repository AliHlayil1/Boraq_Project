import 'package:boraq_project/app/boraq_app.dart';
import 'package:boraq_project/core/navigation/admin_destination.dart';
import 'package:boraq_project/core/navigation/open_destination.dart';
import 'package:boraq_project/features/auth/data/auth_repository_provider.dart';
import 'package:boraq_project/features/auth/domain/repositories/auth_repository.dart';
import 'package:boraq_project/features/buses/data/buses_repository_provider.dart';
import 'package:boraq_project/features/buses/data/repositories/demo_buses_repository.dart';
import 'package:boraq_project/features/buses/domain/repositories/buses_repository.dart';
import 'package:boraq_project/features/dashboard/data/dashboard_repository_provider.dart';
import 'package:boraq_project/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:boraq_project/features/drivers/data/drivers_repository_provider.dart';
import 'package:boraq_project/features/drivers/data/repositories/demo_drivers_repository.dart';
import 'package:boraq_project/features/drivers/domain/repositories/drivers_repository.dart';
import 'package:boraq_project/features/trips/data/trips_repository_provider.dart';
import 'package:boraq_project/features/trips/domain/repositories/trips_repository.dart';

import 'fake_auth_repository.dart';
import 'fake_trips_repository.dart';

/// The whole app on fakes. It has a dashboard only when [dashboard] is given,
/// as in the demo app.
BoraqApp testApp({
  AuthRepository? auth,
  TripsRepository? trips,
  BusesRepository? buses,
  DriversRepository? drivers,
  DashboardRepository? dashboard,
}) => BoraqApp(
  overrides: [
    authRepositoryProvider.overrideWithValue(auth ?? FakeAuthRepository()),
    tripsRepositoryProvider.overrideWithValue(trips ?? TestTripsRepository()),
    busesRepositoryProvider.overrideWithValue(buses ?? DemoBusesRepository()),
    driversRepositoryProvider.overrideWithValue(
      drivers ?? DemoDriversRepository(),
    ),
    if (dashboard != null) ...[
      dashboardRepositoryProvider.overrideWithValue(dashboard),
      builtDestinationsProvider.overrideWithValue(const [
        AdminDestination.dashboard,
        AdminDestination.trips,
        AdminDestination.buses,
        AdminDestination.drivers,
      ]),
    ],
  ],
);
