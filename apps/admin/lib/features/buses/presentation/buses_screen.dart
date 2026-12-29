import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_admin_shell.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_page_header.dart';
import 'package:boraq_shared/core/widgets/boraq_summary_grid.dart';
import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';

import '../domain/entities/bus.dart';
import 'buses_providers.dart';
import 'widgets/bus_details_dialog.dart';
import 'widgets/bus_form_dialog.dart';
import 'widgets/buses_table.dart';

class BusesScreen extends ConsumerWidget {
  const BusesScreen({super.key});

  /// Adds a bus, or edits [bus] when given.
  Future<void> _showForm(
    BuildContext context,
    WidgetRef ref, [
    Bus? bus,
  ]) async {
    final fleet = ref.read(busFleetProvider.notifier);
    final isSaved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BusFormDialog(
        bus: bus,
        onSubmit: (draft) => fleet.save(draft, bus: bus),
      ),
    );
    if (isSaved != true || !context.mounted) return;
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
  Widget build(BuildContext context, WidgetRef ref) {
    return BoraqPage(
      child: BoraqAsyncView(
        value: ref.watch(busFleetProvider),
        onRetry: () => ref.invalidate(busFleetProvider),
        builder: (fleet) => _content(context, ref, fleet),
      ),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, BusFleet fleet) {
    final canManage = ref.watch(sessionProvider)?.canManageBuses ?? false;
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
                onPressed: () => _showForm(context, ref),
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
          buses: ref.watch(visibleBusesProvider),
          isFleetEmpty: fleet.buses.isEmpty,
          status: ref.watch(busStatusFilterProvider),
          onStatusChanged: ref.read(busStatusFilterProvider.notifier).show,
          onShowDetails: (bus) => showDialog<void>(
            context: context,
            builder: (_) => BusDetailsDialog(bus: bus),
          ),
          onEdit: canManage ? (bus) => _showForm(context, ref, bus) : null,
        ),
      ],
    );
  }
}
