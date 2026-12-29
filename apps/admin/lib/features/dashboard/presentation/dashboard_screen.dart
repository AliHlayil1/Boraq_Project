import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/navigation/admin_destination.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_admin_shell.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';

import '../domain/entities/dashboard_snapshot.dart';
import 'dashboard_providers.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/dashboard_kpi_grid.dart';
import 'widgets/recent_bookings_table.dart';
import 'widgets/upcoming_trips_section.dart';
import 'widgets/weekly_trips_chart.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BoraqPage(
      child: BoraqAsyncView(
        value: ref.watch(dashboardProvider),
        onRetry: () => ref.invalidate(dashboardProvider),
        builder: (snapshot) => _content(context, ref, snapshot),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    WidgetRef ref,
    DashboardSnapshot snapshot,
  ) {
    void openTrips() => context.go(AdminDestination.trips.path);
    final period = ref.watch(chartPeriodProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.lg,
      children: [
        DashboardHeader(
          userName: ref.watch(sessionProvider)?.userFirstName ?? '',
          date: snapshot.generatedAt,
          isDemo: snapshot.isDemo,
          onAddTrip: openTrips,
        ),
        DashboardKpiGrid(summary: snapshot.summary),
        WeeklyTripsChart(
          statistics:
              snapshot.tripStatistics[period] ?? const TripStatistics([]),
          period: period,
          referenceDate: snapshot.generatedAt,
          onPeriodChanged: ref.read(chartPeriodProvider.notifier).show,
        ),
        RecentBookingsTable(
          bookings: ref.watch(visibleBookingsProvider),
          status: ref.watch(bookingStatusFilterProvider),
          onStatusChanged: ref.read(bookingStatusFilterProvider.notifier).show,
          onViewAll: () => context.go(AdminDestination.bookings.path),
        ),
        UpcomingTripsSection(
          trips: snapshot.upcomingTrips,
          onViewAll: openTrips,
        ),
      ],
    );
  }
}
