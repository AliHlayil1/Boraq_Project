import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_filter_tabs.dart';
import 'package:boraq_shared/core/widgets/boraq_row_action.dart';
import 'package:boraq_shared/core/widgets/boraq_table.dart';

import '../../domain/entities/bus.dart';
import 'bus_status_badge.dart';

class BusesTable extends StatelessWidget {
  const BusesTable({
    super.key,
    required this.buses,
    required this.isFleetEmpty,
    required this.status,
    required this.onStatusChanged,
    required this.onShowDetails,
    required this.onEdit,
  });

  static const _columns = [
    BoraqTableColumn('رقم اللوحة', flex: 16),
    BoraqTableColumn('اسم الحافلة', flex: 24),
    BoraqTableColumn('السعة المقعدية', flex: 16),
    BoraqTableColumn('توزيع المقاعد', flex: 14),
    BoraqTableColumn('الحالة', flex: 15),
    BoraqTableColumn('إجراءات', flex: 13),
  ];

  final List<Bus> buses;

  /// Whether the company has no buses at all, rather than none that match.
  final bool isFleetEmpty;
  final BusStatus? status;
  final ValueChanged<BusStatus?> onStatusChanged;
  final ValueChanged<Bus> onShowDetails;

  /// Null for staff who may only look.
  final ValueChanged<Bus>? onEdit;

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
                    title: 'سجل الحافلات والأسطول',
                    subtitle: 'بيانات الحافلات المسجلة لدى الشركة',
                  ),
                  BoraqFilterTabs(
                    keyPrefix: 'bus-filter',
                    values: BusStatus.values,
                    labelOf: busStatusLabel,
                    selected: status,
                    onChanged: onStatusChanged,
                  ),
                ],
              ),
            ),
            const Divider(),
            if (isFleetEmpty)
              const BoraqEmptyState(
                icon: Icons.directions_bus_outlined,
                title: 'لا توجد حافلات بعد',
                message: 'تظهر هنا حافلات الشركة بعد إضافتها.',
              )
            else if (buses.isEmpty)
              const BoraqEmptyState(
                icon: Icons.directions_bus_outlined,
                title: 'لا توجد حافلات مطابقة للتصفية الحالية',
                message: 'غيّر حالة الحافلة أو كلمات البحث لعرض النتائج.',
              )
            else
              BoraqTable(
                minWidth: 720,
                columns: _columns,
                rows: [for (final bus in buses) _row(bus)],
              ),
          ],
        ),
      ),
    );
  }

  BoraqTableRow _row(Bus bus) {
    Text cell(String text, TextStyle style) =>
        Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    final onEdit = this.onEdit;

    return BoraqTableRow(
      key: ValueKey(bus.id),
      cells: [
        cell(bus.plate, BoraqText.labelLg.on(BoraqColors.primary)),
        cell(bus.name, BoraqText.bodyMd.on(BoraqColors.onSurface)),
        cell(
          BoraqFormat.seats(bus.layout.seats.length),
          BoraqText.labelMd.on(BoraqColors.onSurface),
        ),
        cell(
          BoraqFormat.ltr(bus.layout.pattern),
          BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
        ),
        BusStatusBadge(status: bus.status),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BoraqRowAction(
              key: ValueKey('details-${bus.plate}'),
              icon: Icons.visibility_outlined,
              tooltip: 'مخطط مقاعد الحافلة ${bus.plate}',
              onPressed: () => onShowDetails(bus),
            ),
            if (onEdit != null)
              BoraqRowAction(
                key: ValueKey('edit-${bus.plate}'),
                icon: Icons.edit_outlined,
                tooltip: 'تعديل الحافلة ${bus.plate}',
                onPressed: () => onEdit(bus),
              ),
          ],
        ),
      ],
    );
  }
}
