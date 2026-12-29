import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_filter_tabs.dart';
import 'package:boraq_shared/core/widgets/boraq_row_action.dart';
import 'package:boraq_shared/core/widgets/boraq_table.dart';

import '../../domain/entities/driver.dart';
import 'driver_status_badge.dart';

class DriversTable extends StatelessWidget {
  const DriversTable({
    super.key,
    required this.drivers,
    required this.isRosterEmpty,
    required this.status,
    required this.onStatusChanged,
    required this.onShowDetails,
    required this.onEdit,
  });

  static const _columns = [
    BoraqTableColumn('اسم السائق', flex: 26),
    BoraqTableColumn('رقم الهاتف', flex: 22),
    BoraqTableColumn('رقم الرخصة', flex: 20),
    BoraqTableColumn('الحالة', flex: 16),
    BoraqTableColumn('إجراءات', flex: 14),
  ];

  final List<Driver> drivers;

  /// Whether the company has no drivers at all, rather than none that match.
  final bool isRosterEmpty;
  final DriverStatus? status;
  final ValueChanged<DriverStatus?> onStatusChanged;
  final ValueChanged<Driver> onShowDetails;

  /// Null for staff who may only look.
  final ValueChanged<Driver>? onEdit;

  @override
  Widget build(BuildContext context) {
    return BoraqCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(11)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: BoraqSpacing.md,
                runSpacing: 12,
                children: [
                  const BoraqSectionTitle(
                    title: 'سجل السائقين',
                    subtitle: 'بيانات السائقين المسجلين لدى الشركة',
                  ),
                  BoraqFilterTabs(
                    keyPrefix: 'driver-filter',
                    values: DriverStatus.values,
                    labelOf: driverStatusLabel,
                    selected: status,
                    onChanged: onStatusChanged,
                  ),
                ],
              ),
            ),
            const Divider(),
            if (isRosterEmpty)
              const BoraqEmptyState(
                icon: Icons.badge_outlined,
                title: 'لا يوجد سائقون بعد',
                message: 'يظهر هنا سائقو الشركة بعد إضافتهم.',
              )
            else if (drivers.isEmpty)
              const BoraqEmptyState(
                icon: Icons.badge_outlined,
                title: 'لا يوجد سائقون مطابقون للتصفية الحالية',
                message: 'غيّر حالة السائق أو كلمات البحث لعرض النتائج.',
              )
            else
              BoraqTable(
                minWidth: 720,
                columns: _columns,
                rows: [for (final driver in drivers) _row(driver)],
              ),
          ],
        ),
      ),
    );
  }

  BoraqTableRow _row(Driver driver) {
    Text cell(String text, TextStyle style) =>
        Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    final license = driver.licenseNumber;
    final onEdit = this.onEdit;

    return BoraqTableRow(
      key: ValueKey(driver.id),
      cells: [
        cell(driver.name, BoraqText.labelLg.on(BoraqColors.onSurface)),
        cell(
          BoraqFormat.ltr(driver.phone),
          BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
        ),
        cell(
          license == null ? 'غير مسجل' : BoraqFormat.ltr(license),
          BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
        ),
        DriverStatusBadge(status: driver.status),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BoraqRowAction(
              key: ValueKey('details-${driver.id}'),
              icon: Icons.visibility_outlined,
              tooltip: 'بيانات السائق ${driver.name}',
              onPressed: () => onShowDetails(driver),
            ),
            if (onEdit != null)
              BoraqRowAction(
                key: ValueKey('edit-${driver.id}'),
                icon: Icons.edit_outlined,
                tooltip: 'تعديل السائق ${driver.name}',
                onPressed: () => onEdit(driver),
              ),
          ],
        ),
      ],
    );
  }
}
