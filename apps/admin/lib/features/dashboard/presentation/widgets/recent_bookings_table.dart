import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_badge.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_filter_tabs.dart';
import 'package:boraq_shared/core/widgets/boraq_table.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart'
    show BookingStatus;
import 'package:boraq_shared/features/bookings/presentation/booking_labels.dart';

import '../../domain/entities/dashboard_snapshot.dart';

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
                    subtitle: 'آخر 10 حجوزات من المكتب وتطبيق العميل',
                  ),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: BoraqSpacing.sm,
                    runSpacing: BoraqSpacing.sm,
                    children: [
                      BoraqFilterTabs(
                        keyPrefix: 'booking-filter',
                        values: BookingStatus.values,
                        labelOf: bookingStatusLabel,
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
        cell(booking.trip.route),
        cell(
          BoraqFormat.dateAndTime(booking.trip.departureAt),
          BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
        ),
        cell('${booking.passengerCount}'),
        cell(
          BoraqFormat.syp(booking.amountSyp),
          BoraqText.labelLg.on(BoraqColors.onSurface),
        ),
        BoraqBadge(
          label: bookingStatusLabel(booking.status),
          tone: bookingStatusTone(booking.status),
          showDot: true,
          verticalPadding: 4,
        ),
      ],
    );
  }
}
