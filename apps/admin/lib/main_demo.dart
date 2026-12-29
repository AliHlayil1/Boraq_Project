import 'package:flutter/widgets.dart';

import 'package:boraq_shared/app/boraq_app.dart';

import 'app/boraq_router.dart';

import 'package:boraq_shared/features/auth/data/auth_repository_provider.dart';
import 'package:boraq_shared/features/auth/data/repositories/demo_auth_repository.dart';

import 'features/bookings/data/bookings_repository_provider.dart';
import 'features/bookings/data/repositories/demo_bookings_repository.dart';
import 'features/buses/data/buses_repository_provider.dart';
import 'features/buses/data/repositories/demo_buses_repository.dart';
import 'features/dashboard/data/dashboard_repository_provider.dart';
import 'features/dashboard/data/repositories/demo_dashboard_repository.dart';
import 'features/drivers/data/drivers_repository_provider.dart';
import 'features/drivers/data/repositories/demo_drivers_repository.dart';
import 'features/employees/data/repositories/demo_staff_repository.dart';
import 'features/employees/data/staff_repository_provider.dart';
import 'features/expenses/data/expenses_repository_provider.dart';
import 'features/expenses/data/repositories/demo_expenses_repository.dart';

import 'package:boraq_shared/features/notifications/data/notifications_repository_provider.dart';
import 'package:boraq_shared/features/notifications/data/repositories/demo_notifications_repository.dart';

import 'features/passengers/data/passengers_repository_provider.dart';
import 'features/passengers/data/repositories/demo_passengers_repository.dart';
import 'features/payments/data/payments_repository_provider.dart';
import 'features/payments/data/repositories/demo_payments_repository.dart';
import 'features/reports/data/reports_repository_provider.dart';
import 'features/reports/data/repositories/demo_reports_repository.dart';
import 'features/trips/data/repositories/demo_trips_repository.dart';
import 'features/trips/data/trips_repository_provider.dart';

/// The app on sample data, without a server:
/// `flutter run -d chrome -t lib/main_demo.dart`.
void main() {
  final bookings = DemoBookingsRepository();
  runApp(
    BoraqApp(
      title: dashboardTitle,
      router: routerProvider,
      overrides: [
        authRepositoryProvider.overrideWithValue(DemoAuthRepository()),
        tripsRepositoryProvider.overrideWithValue(DemoTripsRepository()),
        bookingsRepositoryProvider.overrideWithValue(bookings),
        passengersRepositoryProvider.overrideWithValue(
          DemoPassengersRepository(bookings),
        ),
        paymentsRepositoryProvider.overrideWithValue(
          DemoPaymentsRepository(bookings),
        ),
        expensesRepositoryProvider.overrideWithValue(DemoExpensesRepository()),
        busesRepositoryProvider.overrideWithValue(DemoBusesRepository()),
        driversRepositoryProvider.overrideWithValue(DemoDriversRepository()),
        staffRepositoryProvider.overrideWithValue(DemoStaffRepository()),
        reportsRepositoryProvider.overrideWithValue(DemoReportsRepository()),
        notificationsRepositoryProvider.overrideWithValue(
          DemoNotificationsRepository(),
        ),
        dashboardRepositoryProvider.overrideWithValue(
          DemoDashboardRepository(),
        ),
      ],
    ),
  );
}
