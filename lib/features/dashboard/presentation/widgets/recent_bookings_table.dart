import 'package:material_ui/material_ui.dart';

import '../../../../core/formatting/boraq_formatters.dart';
import '../../../../core/theme/boraq_theme.dart';
import '../../../../core/widgets/boraq_badge.dart';
import '../../../../core/widgets/boraq_card.dart';
import '../../../../core/widgets/boraq_empty_state.dart';
import '../../../../core/widgets/boraq_filter_tabs.dart';
import '../../../../core/widgets/boraq_table.dart';
import '../../domain/entities/dashboard_snapshot.dart';

String _statusLabel(BookingStatus status) => switch (status) {
  BookingStatus.confirmed => 'مؤكدة',
  BookingStatus.pending => 'قيد الانتظار',
  BookingStatus.cancelled => 'ملغاة',
};

class RecentBookingsTable extends StatelessWidget {
  const RecentBookingsTable({
    super.key,
    required this.bookings,
    required this.status,
    required this.onStatusChanged,
    required this.onViewAll,
  });

  static const _columns = [
    BoraqTableColumn('رقم الحجز', flex: 13),
    BoraqTableColumn('اسم العميل', flex: 13),
    BoraqTableColumn('الرحلة', flex: 16),
    BoraqTableColumn('تاريخ الرحلة', flex: 22),
    BoraqTableColumn('عدد المسافرين', flex: 13),
    BoraqTableColumn('المبلغ', flex: 16),
    BoraqTableColumn('حالة الحجز', flex: 16),
  ];

  final List<RecentBooking> bookings;

  /// The selected status tab, or null for all bookings.
  final BookingStatus? status;
  final ValueChanged<BookingStatus?> onStatusChanged;
  final VoidCallback onViewAll;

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
                spacing: BoraqSpacing.sm,
                runSpacing: 12,
                children: [
                  const BoraqSectionTitle(
                    title: 'أحدث الحجوزات',
                    subtitle: 'متابعة الحجوزات المسجلة عبر المكاتب والمنصة الإلكترونية',
                  ),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: BoraqSpacing.sm,
                    runSpacing: BoraqSpacing.sm,
                    children: [
                      BoraqFilterTabs(
                        keyPrefix: 'booking-filter',
                        values: BookingStatus.values,
                        labelOf: _statusLabel,
                        selected: status,
                        onChanged: onStatusChanged,
                      ),
                      OutlinedButton(
                        onPressed: onViewAll,
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: BoraqSpacing.sm,
                          children: [
                            Text('عرض جميع الحجوزات'),
                            Icon(Icons.arrow_forward, size: 16),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(),
            if (bookings.isEmpty)
              const BoraqEmptyState(
                icon: Icons.search_off,
                title: 'لا توجد حجوزات مطابقة',
                message: 'جرّب تعديل كلمات البحث أو تصفية الحالة لعرض النتائج.',
              )
            else
              BoraqTable(
                minWidth: 780,
                columns: _columns,
                rows: [for (final booking in bookings) _row(booking)],
              ),
          ],
        ),
      ),
    );
  }

  static BoraqTableRow _row(RecentBooking booking) {
    final body = BoraqText.bodyMd.on(BoraqColors.onSurface);
    Text cell(String text, [TextStyle? style]) => Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style ?? body,
    );

    return BoraqTableRow(
      key: ValueKey(booking.reference),
      cells: [
        Text(
          booking.reference,
          textDirection: TextDirection.ltr,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: BoraqText.monoMd.on(BoraqColors.primary),
        ),
        cell(booking.customer),
        cell('${booking.origin} – ${booking.destination}'),
        cell(
          BoraqFormat.dateAndTime(booking.departureAt),
          BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
        ),
        cell('${booking.passengerCount}'),
        cell(
          BoraqFormat.syp(booking.amountSyp),
          BoraqText.labelLg.on(BoraqColors.onSurface),
        ),
        BoraqBadge(
          label: _statusLabel(booking.status),
          tone: switch (booking.status) {
            BookingStatus.confirmed => BoraqTone.success,
            BookingStatus.pending => BoraqTone.warning,
            BookingStatus.cancelled => BoraqTone.error,
          },
          showDot: true,
          verticalPadding: 4,
        ),
      ],
    );
  }
}
