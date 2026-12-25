import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/admin_destination.dart';
import '../../../core/navigation/open_destination.dart';
import '../../../core/theme/boraq_theme.dart';
import '../../../core/widgets/boraq_admin_shell.dart';
import '../../../core/widgets/boraq_async_view.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/entities/dashboard_snapshot.dart';
import 'dashboard_providers.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/dashboard_kpi_grid.dart';
import 'widgets/recent_activity_card.dart';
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
    void openTrips() => openDestination(context, ref, AdminDestination.trips);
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
        _ChartAndActivity(
          chart: WeeklyTripsChart(
            statistics:
                snapshot.tripStatistics[period] ?? const TripStatistics([]),
            period: period,
            referenceDate: snapshot.generatedAt,
            onPeriodChanged: ref.read(chartPeriodProvider.notifier).show,
          ),
          activity: RecentActivityCard(activities: snapshot.activities),
        ),
        RecentBookingsTable(
          bookings: ref.watch(visibleBookingsProvider),
          status: ref.watch(bookingStatusFilterProvider),
          onStatusChanged: ref.read(bookingStatusFilterProvider.notifier).show,
          onViewAll: () =>
              openDestination(context, ref, AdminDestination.bookings),
        ),
        UpcomingTripsSection(
          trips: snapshot.upcomingTrips,
          onViewAll: openTrips,
        ),
      ],
    );
  }
}

/// Two-thirds chart, one-third activity; stacked when space is tight.
class _ChartAndActivity extends StatelessWidget {
  const _ChartAndActivity({required this.chart, required this.activity});

  final Widget chart;
  final Widget activity;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 860) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: BoraqSpacing.lg,
            children: [chart, activity],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: BoraqSpacing.lg,
            children: [
              Expanded(flex: 2, child: chart),
              Expanded(child: activity),
            ],
          ),
        );
      },
    );
  }
}
