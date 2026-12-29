import 'package:boraq_shared/app/boraq_app.dart';
import 'package:boraq_project/app/boraq_router.dart';
import 'package:boraq_shared/features/auth/data/auth_repository_provider.dart';
import 'package:boraq_shared/features/auth/domain/repositories/auth_repository.dart';
import 'package:boraq_project/features/bookings/data/bookings_repository_provider.dart';
import 'package:boraq_project/features/bookings/data/repositories/demo_bookings_repository.dart';
import 'package:boraq_project/features/bookings/domain/repositories/bookings_repository.dart';
import 'package:boraq_project/features/buses/data/buses_repository_provider.dart';
import 'package:boraq_project/features/buses/data/repositories/demo_buses_repository.dart';
import 'package:boraq_project/features/buses/domain/repositories/buses_repository.dart';
import 'package:boraq_project/features/dashboard/data/dashboard_repository_provider.dart';
import 'package:boraq_project/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:boraq_project/features/drivers/data/drivers_repository_provider.dart';
import 'package:boraq_project/features/drivers/data/repositories/demo_drivers_repository.dart';
import 'package:boraq_project/features/drivers/domain/repositories/drivers_repository.dart';
import 'package:boraq_project/features/employees/data/repositories/demo_staff_repository.dart';
import 'package:boraq_project/features/employees/data/staff_repository_provider.dart';
import 'package:boraq_project/features/employees/domain/repositories/staff_repository.dart';
import 'package:boraq_project/features/expenses/data/expenses_repository_provider.dart';
import 'package:boraq_project/features/expenses/data/repositories/demo_expenses_repository.dart';
import 'package:boraq_project/features/expenses/domain/repositories/expenses_repository.dart';
import 'package:boraq_shared/features/notifications/data/notifications_repository_provider.dart';
import 'package:boraq_shared/features/notifications/data/repositories/demo_notifications_repository.dart';
import 'package:boraq_shared/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:boraq_project/features/passengers/data/passengers_repository_provider.dart';
import 'package:boraq_project/features/passengers/data/repositories/demo_passengers_repository.dart';
import 'package:boraq_project/features/passengers/domain/repositories/passengers_repository.dart';
import 'package:boraq_project/features/payments/data/payments_repository_provider.dart';
import 'package:boraq_project/features/payments/data/repositories/demo_payments_repository.dart';
import 'package:boraq_project/features/payments/domain/repositories/payments_repository.dart';
import 'package:boraq_project/features/reports/data/reports_repository_provider.dart';
import 'package:boraq_project/features/reports/data/repositories/demo_reports_repository.dart';
import 'package:boraq_project/features/reports/domain/repositories/reports_repository.dart';
import 'package:boraq_project/features/trips/data/trips_repository_provider.dart';
import 'package:boraq_project/features/trips/domain/repositories/trips_repository.dart';

import 'package:boraq_test_support/fake_auth_repository.dart';

import 'fake_dashboard_repository.dart';
import 'fake_trips_repository.dart';

/// The whole app on fakes.
BoraqApp testApp({
  AuthRepository? auth,
  TripsRepository? trips,
  BusesRepository? buses,
  DriversRepository? drivers,
  BookingsRepository? bookings,
  PaymentsRepository? payments,
  PassengersRepository? passengers,
  StaffRepository? staff,
  ExpensesRepository? expenses,
  ReportsRepository? reports,
  NotificationsRepository? notifications,
  DashboardRepository? dashboard,
}) {
  final bookingsRepository = bookings ?? DemoBookingsRepository();
  return BoraqApp(
    title: dashboardTitle,
    router: routerProvider,
    overrides: [
      authRepositoryProvider.overrideWithValue(auth ?? FakeAuthRepository()),
      tripsRepositoryProvider.overrideWithValue(trips ?? TestTripsRepository()),
      busesRepositoryProvider.overrideWithValue(buses ?? DemoBusesRepository()),
      driversRepositoryProvider.overrideWithValue(
        drivers ?? DemoDriversRepository(),
      ),
      bookingsRepositoryProvider.overrideWithValue(bookingsRepository),
      passengersRepositoryProvider.overrideWithValue(
        passengers ?? DemoPassengersRepository(bookingsRepository),
      ),
      paymentsRepositoryProvider.overrideWithValue(
        payments ?? DemoPaymentsRepository(bookingsRepository),
      ),
      expensesRepositoryProvider.overrideWithValue(
        expenses ?? DemoExpensesRepository(clock: () => designDate),
      ),
      staffRepositoryProvider.overrideWithValue(staff ?? DemoStaffRepository()),
      reportsRepositoryProvider.overrideWithValue(
        reports ?? DemoReportsRepository(clock: () => designDate),
      ),
      notificationsRepositoryProvider.overrideWithValue(
        notifications ?? DemoNotificationsRepository(clock: () => designDate),
      ),
      dashboardRepositoryProvider.overrideWithValue(
        dashboard ?? designRepository(),
      ),
    ],
  );
}
