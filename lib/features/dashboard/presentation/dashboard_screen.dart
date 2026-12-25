import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/admin_destination.dart';
import '../../../core/session/admin_session.dart';
import '../../../core/theme/boraq_theme.dart';
import '../../../core/widgets/boraq_admin_shell.dart';
import '../../../core/widgets/boraq_page_message.dart';
import '../domain/entities/dashboard_snapshot.dart';
import '../domain/use_cases/load_dashboard.dart';
import 'dashboard_controller.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/dashboard_kpi_grid.dart';
import 'widgets/recent_activity_card.dart';
import 'widgets/recent_bookings_table.dart';
import 'widgets/upcoming_trips_section.dart';
import 'widgets/weekly_trips_chart.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.session,
    required this.loadDashboard,
    required this.onNavigate,
    required this.onSignOut,
  });

  final AdminSession session;
  final LoadDashboard loadDashboard;
  final ValueChanged<AdminDestination> onNavigate;
  final VoidCallback onSignOut;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final _controller = DashboardController(widget.loadDashboard);

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BoraqAdminShell(
      session: widget.session,
      destination: AdminDestination.dashboard,
      pageTitle: 'لوحة التحكم',
      onNavigate: widget.onNavigate,
      onSignOut: widget.onSignOut,
      onSearch: _controller.search,
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => switch (_controller.status) {
          DashboardStatus.loading => const BoraqPageMessage.loading(),
          DashboardStatus.failure => BoraqPageMessage.failure(
            onRetry: _controller.load,
          ),
          DashboardStatus.ready => _DashboardContent(
            session: widget.session,
            controller: _controller,
            snapshot: _controller.snapshot!,
            onNavigate: widget.onNavigate,
          ),
        },
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.session,
    required this.controller,
    required this.snapshot,
    required this.onNavigate,
  });

  final AdminSession session;
  final DashboardController controller;
  final DashboardSnapshot snapshot;
  final ValueChanged<AdminDestination> onNavigate;

  @override
  Widget build(BuildContext context) {
    void openTrips() => onNavigate(AdminDestination.trips);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.lg,
      children: [
        DashboardHeader(
          userName: session.userFirstName,
          date: snapshot.generatedAt,
          isDemo: snapshot.isDemo,
          onAddTrip: openTrips,
        ),
        DashboardKpiGrid(summary: snapshot.summary),
        _ChartAndActivity(
          chart: WeeklyTripsChart(
            statistics: controller.tripStatistics,
            period: controller.period,
            referenceDate: snapshot.generatedAt,
            onPeriodChanged: controller.selectPeriod,
          ),
          activity: RecentActivityCard(activities: snapshot.activities),
        ),
        RecentBookingsTable(
          bookings: controller.visibleBookings,
          status: controller.bookingStatus,
          onStatusChanged: controller.filterByStatus,
          onViewAll: () => onNavigate(AdminDestination.bookings),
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
