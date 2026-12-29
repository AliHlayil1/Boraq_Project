import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/navigation/admin_destination.dart';
import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';

import '../features/auth/presentation/sign_in_screen.dart';
import '../features/bookings/presentation/bookings_screen.dart';
import '../features/buses/presentation/buses_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/drivers/presentation/drivers_screen.dart';
import '../features/employees/presentation/employees_screen.dart';
import '../features/expenses/presentation/expenses_screen.dart';
import '../features/notifications/presentation/notifications_screen.dart';
import '../features/passengers/presentation/passengers_screen.dart';
import '../features/payments/presentation/payments_screen.dart';
import '../features/reports/presentation/reports_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/trips/presentation/trips_screen.dart';
import 'admin_shell_page.dart';

const dashboardTitle = 'بُراق | إدارة النقل بين المحافظات';

const _signInPath = '/sign-in';

/// Every screen has an address. Without a session only sign-in opens.
final routerProvider = Provider<GoRouter>((ref) {
  final sessionChanges = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => sessionChanges.value++);

  final router = GoRouter(
    refreshListenable: sessionChanges,
    redirect: (_, state) {
      final path = state.uri.path;
      final session = ref.read(sessionProvider);
      if (session == null) {
        return path == _signInPath ? null : _signInPath;
      }
      final open = AdminDestination.values.where(session.canOpen);
      return open.any((destination) => destination.path == path)
          ? null
          : open.first.path;
    },
    onException: (_, _, router) => router.go('/'),
    routes: [
      // Always redirected.
      GoRoute(path: '/', builder: (_, _) => const SizedBox.shrink()),
      GoRoute(
        path: _signInPath,
        pageBuilder: (_, state) =>
            NoTransitionPage(key: state.pageKey, child: const SignInScreen()),
      ),
      ShellRoute(
        pageBuilder: (_, state, child) => NoTransitionPage(
          key: state.pageKey,
          child: AdminShellPage(
            destination: AdminDestination.values.firstWhere(
              (destination) => destination.path == state.uri.path,
            ),
            child: child,
          ),
        ),
        routes: [
          for (final (destination, screen) in const [
            (AdminDestination.dashboard, DashboardScreen()),
            (AdminDestination.trips, TripsScreen()),
            (AdminDestination.bookings, BookingsScreen()),
            (AdminDestination.passengers, PassengersScreen()),
            (AdminDestination.buses, BusesScreen()),
            (AdminDestination.drivers, DriversScreen()),
            (AdminDestination.employees, EmployeesScreen()),
            (AdminDestination.payments, PaymentsScreen()),
            (AdminDestination.expenses, ExpensesScreen()),
            (AdminDestination.reports, ReportsScreen()),
            (AdminDestination.notifications, NotificationsScreen()),
            (AdminDestination.settings, SettingsScreen()),
          ])
            GoRoute(
              path: destination.path,
              pageBuilder: (_, state) =>
                  NoTransitionPage(key: state.pageKey, child: screen),
            ),
        ],
      ),
    ],
  );
  ref
    ..onDispose(router.dispose)
    ..onDispose(sessionChanges.dispose);
  return router;
});
