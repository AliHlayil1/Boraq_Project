import 'package:material_ui/material_ui.dart';

import '../../../core/formatting/boraq_formatters.dart';
import '../../../core/navigation/admin_destination.dart';
import '../../../core/session/admin_session.dart';
import '../../../core/theme/boraq_theme.dart';
import '../../../core/widgets/boraq_admin_shell.dart';
import '../../../core/widgets/boraq_page_header.dart';
import '../../../core/widgets/boraq_page_message.dart';
import '../domain/entities/trip.dart';
import '../domain/entities/trips_overview.dart';
import '../domain/repositories/trips_repository.dart';
import 'trips_controller.dart';
import 'widgets/trip_details_dialog.dart';
import 'widgets/trip_form_dialog.dart';
import 'widgets/trips_summary_grid.dart';
import 'widgets/trips_table.dart';

class TripsScreen extends StatefulWidget {
  const TripsScreen({
    super.key,
    required this.session,
    required this.repository,
    required this.onNavigate,
    required this.onSignOut,
  });

  final AdminSession session;
  final TripsRepository repository;
  final ValueChanged<AdminDestination> onNavigate;
  final VoidCallback onSignOut;

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  late final _controller = TripsController(widget.repository);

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

  Future<void> _scheduleTrip(TripsOverview overview) => _openForm(
    TripFormDialog(
      overview: overview,
      day: _controller.day,
      onSubmit: (draft) async {
        await _controller.schedule(draft);
        return 'تمت جدولة الرحلة';
      },
    ),
  );

  Future<void> _editTrip(TripsOverview overview, Trip trip) {
    final reference = BoraqFormat.ltr(trip.reference);
    return _openForm(
      TripFormDialog(
        overview: overview,
        day: _controller.day,
        trip: trip,
        onSubmit: (draft) async {
          await _controller.update(trip, draft);
          return 'تم حفظ تعديلات الرحلة $reference';
        },
        onCancelTrip: () async {
          await _controller.cancel(trip);
          return 'تم إلغاء الرحلة $reference';
        },
      ),
    );
  }

  Future<void> _showDetails(TripsOverview overview, Trip trip) =>
      showDialog<void>(
        context: context,
        builder: (_) => TripDetailsDialog(
          trip: trip,
          today: overview.generatedAt,
          onAddExpense: widget.session.canManageTrips
              ? (expense) => _controller.addExpense(trip, expense)
              : null,
        ),
      );

  /// Shows [form] and announces the message it closes with, if any.
  Future<void> _openForm(TripFormDialog form) async {
    final message = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => form,
    );
    if (message == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickDay(DateTime today) async {
    final day = await showDatePicker(
      context: context,
      initialDate: _controller.day,
      firstDate: today.subtract(tripPlanningHorizon),
      lastDate: today.add(tripPlanningHorizon),
    );
    if (day != null && mounted) _controller.showDay(day);
  }

  @override
  Widget build(BuildContext context) {
    return BoraqAdminShell(
      session: widget.session,
      destination: AdminDestination.trips,
      pageTitle: 'إدارة الرحلات',
      onNavigate: widget.onNavigate,
      onSignOut: widget.onSignOut,
      onSearch: _controller.search,
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => switch (_controller.status) {
          TripsLoadStatus.loading => const BoraqPageMessage.loading(),
          TripsLoadStatus.failure => BoraqPageMessage.failure(
            onRetry: _controller.load,
          ),
          TripsLoadStatus.ready => _content(_controller.overview!),
        },
      ),
    );
  }

  Widget _content(TripsOverview overview) {
    final canManage = widget.session.canManageTrips;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.lg,
      children: [
        BoraqPageHeader(
          title: 'إدارة الرحلات وجدولة المسارات الداخلية',
          subtitle:
              'تنظيم مواعيد الانطلاق بين المحافظات، تخصيص الحافلات والسائقين، '
              'ومتابعة الإشغال الفوري.',
          isDemo: overview.isDemo,
          actions: [
            if (canManage)
              FilledButton.icon(
                onPressed: () => _scheduleTrip(overview),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('جدولة رحلة جديدة'),
                style: const ButtonStyle(
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
          ],
        ),
        TripsSummaryGrid(summary: overview.summary),
        TripsTable(
          trips: _controller.visibleTrips,
          day: _controller.day,
          onPickDay: () => _pickDay(overview.generatedAt),
          cities: overview.cities,
          city: _controller.city,
          onCityChanged: _controller.filterByCity,
          status: _controller.tripStatus,
          onStatusChanged: _controller.filterByStatus,
          onShowDetails: (trip) => _showDetails(overview, trip),
          onEdit: canManage ? (trip) => _editTrip(overview, trip) : null,
        ),
      ],
    );
  }
}
