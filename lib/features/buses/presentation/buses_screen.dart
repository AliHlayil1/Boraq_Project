import 'package:material_ui/material_ui.dart';

import '../../../core/formatting/boraq_formatters.dart';
import '../../../core/navigation/admin_destination.dart';
import '../../../core/session/admin_session.dart';
import '../../../core/theme/boraq_theme.dart';
import '../../../core/widgets/boraq_admin_shell.dart';
import '../../../core/widgets/boraq_page_header.dart';
import '../../../core/widgets/boraq_page_message.dart';
import '../../../core/widgets/boraq_summary_grid.dart';
import '../domain/entities/bus.dart';
import '../domain/repositories/buses_repository.dart';
import 'buses_controller.dart';
import 'widgets/bus_details_dialog.dart';
import 'widgets/bus_form_dialog.dart';
import 'widgets/buses_table.dart';

class BusesScreen extends StatefulWidget {
  const BusesScreen({
    super.key,
    required this.session,
    required this.repository,
    required this.onNavigate,
    required this.onSignOut,
  });

  final AdminSession session;
  final BusesRepository repository;
  final ValueChanged<AdminDestination> onNavigate;
  final VoidCallback onSignOut;

  @override
  State<BusesScreen> createState() => _BusesScreenState();
}

class _BusesScreenState extends State<BusesScreen> {
  late final _controller = BusesController(widget.repository);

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

  Future<void> _showDetails(Bus bus) => showDialog<void>(
    context: context,
    builder: (_) => BusDetailsDialog(bus: bus),
  );

  /// Adds a bus, or edits [bus] when given.
  Future<void> _openForm([Bus? bus]) async {
    final isSaved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BusFormDialog(
        bus: bus,
        onSubmit: (draft) => _controller.save(draft, bus: bus),
      ),
    );
    if (isSaved != true || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            bus == null ? 'تمت إضافة الحافلة' : 'تم حفظ تعديلات الحافلة',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return BoraqAdminShell(
      session: widget.session,
      destination: AdminDestination.buses,
      pageTitle: 'إدارة الحافلات',
      onNavigate: widget.onNavigate,
      onSignOut: widget.onSignOut,
      onSearch: _controller.search,
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => switch (_controller.loadStatus) {
          BusesLoadStatus.loading => const BoraqPageMessage.loading(),
          BusesLoadStatus.failure => BoraqPageMessage.failure(
            onRetry: _controller.load,
          ),
          BusesLoadStatus.ready => _content(_controller.fleet!),
        },
      ),
    );
  }

  Widget _content(BusFleet fleet) {
    final canManage = widget.session.canManageBuses;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.lg,
      children: [
        BoraqPageHeader(
          title: 'إدارة الحافلات والأسطول',
          subtitle: 'بيانات الحافلات وتصميم مخطط المقاعد لكل حافلة.',
          isDemo: fleet.isDemo,
          actions: [
            if (canManage)
              FilledButton.icon(
                key: const ValueKey('add-bus'),
                onPressed: _openForm,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('إضافة حافلة جديدة'),
              ),
          ],
        ),
        BoraqSummaryGrid(
          cards: [
            BoraqSummaryCard(
              title: 'إجمالي الأسطول',
              value: BoraqFormat.buses(fleet.buses.length),
              icon: Icons.directions_bus_outlined,
              iconBackground: BoraqColors.primaryContainer,
              iconColor: BoraqColors.primary,
            ),
            BoraqSummaryCard(
              title: 'حافلات متاحة',
              value: BoraqFormat.buses(fleet.count(BusStatus.available)),
              icon: Icons.check_circle_outline,
              iconBackground: BoraqColors.successContainer,
              iconColor: BoraqColors.onSuccessContainer,
            ),
            BoraqSummaryCard(
              title: 'حافلات في رحلة حالياً',
              value: BoraqFormat.buses(fleet.count(BusStatus.onTrip)),
              icon: Icons.route_outlined,
              iconBackground: BoraqColors.accentContainer,
              iconColor: BoraqColors.onAccentContainer,
            ),
            BoraqSummaryCard(
              title: 'حافلات متوقفة',
              value: BoraqFormat.buses(fleet.count(BusStatus.inactive)),
              icon: Icons.block_outlined,
              iconBackground: BoraqColors.errorContainer,
              iconColor: BoraqColors.onErrorContainer,
            ),
          ],
        ),
        BusesTable(
          buses: _controller.visibleBuses,
          isFleetEmpty: fleet.buses.isEmpty,
          status: _controller.status,
          onStatusChanged: _controller.filterByStatus,
          onShowDetails: _showDetails,
          onEdit: canManage ? _openForm : null,
        ),
      ],
    );
  }
}
