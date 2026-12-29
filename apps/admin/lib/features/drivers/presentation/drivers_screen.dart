import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_admin_shell.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_page_header.dart';
import 'package:boraq_shared/core/widgets/boraq_summary_grid.dart';
import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';

import '../domain/entities/driver.dart';
import 'drivers_providers.dart';
import 'widgets/driver_details_dialog.dart';
import 'widgets/driver_form_dialog.dart';
import 'widgets/drivers_table.dart';

class DriversScreen extends ConsumerWidget {
  const DriversScreen({super.key});

  /// Adds a driver, or edits [driver] when given.
  Future<void> _showForm(
    BuildContext context,
    WidgetRef ref, [
    Driver? driver,
  ]) async {
    final roster = ref.read(driverRosterProvider.notifier);
    final isSaved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => DriverFormDialog(
        driver: driver,
        onSubmit: (draft) => roster.save(draft, driver: driver),
      ),
    );
    if (isSaved != true || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            driver == null ? 'تمت إضافة السائق' : 'تم حفظ تعديلات السائق',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BoraqPage(
      child: BoraqAsyncView(
        value: ref.watch(driverRosterProvider),
        onRetry: () => ref.invalidate(driverRosterProvider),
        builder: (roster) => _content(context, ref, roster),
      ),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, DriverRoster roster) {
    final canManage = ref.watch(sessionProvider)?.canManageDrivers ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.lg,
      children: [
        BoraqPageHeader(
          title: 'سائقو الشركة',
          subtitle: 'بيانات السائقين الذين تُسند إليهم رحلات الشركة.',
          isDemo: roster.isDemo,
          actions: [
            if (canManage)
              FilledButton.icon(
                key: const ValueKey('add-driver'),
                onPressed: () => _showForm(context, ref),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('إضافة سائق جديد'),
              ),
          ],
        ),
        BoraqSummaryGrid(
          cards: [
            BoraqSummaryCard(
              title: 'إجمالي السائقين',
              value: BoraqFormat.drivers(roster.drivers.length),
              icon: Icons.badge_outlined,
              iconBackground: BoraqColors.primaryContainer,
              iconColor: BoraqColors.primary,
            ),
            BoraqSummaryCard(
              title: 'سائقون متاحون',
              value: BoraqFormat.drivers(roster.count(DriverStatus.available)),
              icon: Icons.check_circle_outline,
              iconBackground: BoraqColors.successContainer,
              iconColor: BoraqColors.onSuccessContainer,
            ),
            BoraqSummaryCard(
              title: 'في رحلة حالياً',
              value: BoraqFormat.drivers(roster.count(DriverStatus.onTrip)),
              icon: Icons.route_outlined,
              iconBackground: BoraqColors.accentContainer,
              iconColor: BoraqColors.onAccentContainer,
            ),
            BoraqSummaryCard(
              title: 'سائقون متوقفون',
              value: BoraqFormat.drivers(roster.count(DriverStatus.inactive)),
              icon: Icons.block_outlined,
              iconBackground: BoraqColors.errorContainer,
              iconColor: BoraqColors.onErrorContainer,
            ),
          ],
        ),
        DriversTable(
          drivers: ref.watch(visibleDriversProvider),
          isRosterEmpty: roster.drivers.isEmpty,
          status: ref.watch(driverStatusFilterProvider),
          onStatusChanged: ref.read(driverStatusFilterProvider.notifier).show,
          onShowDetails: (driver) => showDialog<void>(
            context: context,
            builder: (_) => DriverDetailsDialog(driver: driver),
          ),
          onEdit: canManage
              ? (driver) => _showForm(context, ref, driver)
              : null,
        ),
      ],
    );
  }
}
