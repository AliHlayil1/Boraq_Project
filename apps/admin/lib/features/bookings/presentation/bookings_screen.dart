import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/navigation/admin_destination.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_admin_shell.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_filter_tabs.dart';
import 'package:boraq_shared/core/widgets/boraq_list_card.dart';
import 'package:boraq_shared/core/widgets/boraq_notice.dart';
import 'package:boraq_shared/core/widgets/boraq_page_header.dart';
import 'package:boraq_shared/core/widgets/boraq_period_menu.dart';
import 'package:boraq_shared/core/widgets/boraq_row_action.dart';
import 'package:boraq_shared/core/widgets/boraq_select_menu.dart';
import 'package:boraq_shared/core/widgets/boraq_summary_grid.dart';
import 'package:boraq_shared/core/widgets/boraq_table.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_shared/features/bookings/presentation/booking_labels.dart';

import 'bookings_providers.dart';
import 'widgets/booking_details_dialog.dart';
import 'widgets/booking_form_dialog.dart';

class BookingsScreen extends ConsumerWidget {
  const BookingsScreen({super.key});

  Future<void> _showForm(BuildContext context, WidgetRef ref) async {
    final bookings = ref.read(bookingsProvider.notifier);
    final isSaved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BookingFormDialog(onSubmit: bookings.create),
    );
    if (isSaved == true && context.mounted) {
      showBoraqNotice(context, 'تم تسجيل الحجز');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BoraqPage(
      child: BoraqAsyncView(
        value: ref.watch(bookingsProvider),
        onRetry: () => ref.invalidate(bookingsProvider),
        builder: (overview) => _content(context, ref, overview),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    WidgetRef ref,
    BookingsOverview overview,
  ) {
    final filter = ref.watch(bookingsFilterProvider);
    final filters = ref.read(bookingsFilterProvider.notifier);
    final toReview = overview.bookings.where((it) => it.needsReview).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.lg,
      children: [
        BoraqPageHeader(
          title: 'الحجوزات والتذاكر',
          subtitle: 'مراجعة حجوزات العملاء، وتسجيل الحجوزات المكتبية.',
          isDemo: overview.isDemo,
          actions: [
            FilledButton.icon(
              key: const ValueKey('add-booking'),
              onPressed: () => _showForm(context, ref),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('حجز مكتبي جديد'),
            ),
          ],
        ),
        BoraqSummaryGrid(
          cards: [
            BoraqSummaryCard(
              title: 'إجمالي الحجوزات',
              value: BoraqFormat.bookings(overview.bookings.length),
              icon: Icons.confirmation_number_outlined,
              iconBackground: BoraqColors.primaryContainer,
              iconColor: BoraqColors.primary,
            ),
            BoraqSummaryCard(
              title: 'حجوزات مؤكدة',
              value: BoraqFormat.bookings(
                overview.count({BookingStatus.confirmed}),
              ),
              icon: Icons.verified_outlined,
              iconBackground: BoraqColors.successContainer,
              iconColor: BoraqColors.onSuccessContainer,
            ),
            BoraqSummaryCard(
              title: 'بانتظار القرار',
              value: BoraqFormat.bookings(toReview),
              icon: Icons.hourglass_top_outlined,
              iconBackground: BoraqColors.warningContainer,
              iconColor: BoraqColors.onWarningContainer,
            ),
            BoraqSummaryCard(
              title: 'ملغاة ومرفوضة',
              value: BoraqFormat.bookings(
                overview.count({
                  BookingStatus.cancelled,
                  BookingStatus.rejected,
                }),
              ),
              icon: Icons.cancel_outlined,
              iconBackground: BoraqColors.errorContainer,
              iconColor: BoraqColors.onErrorContainer,
            ),
          ],
        ),
        BoraqListCard(
          title: 'سجل الحجوزات',
          subtitle: 'تظهر الحجوزات غير المحسومة دائماً، مهما كان تاريخها',
          filters: [
            const BoraqPeriodMenu(destination: AdminDestination.bookings),
            BoraqSelectMenu<PaymentMethod?>(
              options: const [null, ...PaymentMethod.values],
              selected: filter.method,
              labelOf: (method) =>
                  method == null ? 'كل طرق الدفع' : paymentMethodLabel(method),
              onChanged: filters.showMethod,
            ),
            BoraqFilterTabs(
              keyPrefix: 'booking-filter',
              values: BookingStatus.values,
              labelOf: bookingStatusLabel,
              selected: filter.status,
              onChanged: filters.showStatus,
            ),
          ],
          empty: overview.bookings.isEmpty
              ? const BoraqEmptyState(
                  icon: Icons.confirmation_number_outlined,
                  title: 'لا توجد حجوزات في هذه الفترة',
                  message: 'اختر فترة أطول، أو سجّل حجزاً مكتبياً.',
                )
              : const BoraqEmptyState(
                  icon: Icons.confirmation_number_outlined,
                  title: 'لا توجد حجوزات مطابقة للتصفية الحالية',
                  message: 'غيّر حالة الحجز أو كلمات البحث لعرض النتائج.',
                ),
          minWidth: 960,
          columns: const [
            BoraqTableColumn('رقم الحجز', flex: 13),
            BoraqTableColumn('المسافر', flex: 18),
            BoraqTableColumn('الرحلة والموعد', flex: 18),
            BoraqTableColumn('المقاعد', flex: 13),
            BoraqTableColumn('المبلغ والدفع', flex: 17),
            BoraqTableColumn('الحالة', flex: 14),
            BoraqTableColumn('إجراءات', flex: 8),
          ],
          rows: [
            for (final booking in ref.watch(visibleBookingsProvider))
              _row(context, booking),
          ],
        ),
      ],
    );
  }

  BoraqTableRow _row(BuildContext context, Booking booking) {
    final payment = booking.lastPayment;
    final passengers = booking.passengers;
    final seats = [for (final passenger in passengers) ?passenger.seatNumber];
    return BoraqTableRow(
      key: ValueKey(booking.reference),
      cells: [
        BoraqCell(
          BoraqFormat.ltr(booking.reference),
          detail: bookingSourceLabel(booking.source),
          style: BoraqText.monoMd.on(BoraqColors.primary),
        ),
        BoraqCell(
          passengers.first.name,
          detail: passengers.length == 1
              ? BoraqFormat.ltr(passengers.first.phone)
              : BoraqFormat.passengers(passengers.length),
        ),
        BoraqCell(
          booking.trip.route,
          detail: BoraqFormat.dateAndTime(booking.trip.departureAt),
        ),
        BoraqCell(
          seats.isEmpty ? '-' : seats.join('، '),
          style: BoraqText.bodyMd.on(BoraqColors.onSurface),
        ),
        BoraqCell(
          BoraqFormat.syp(booking.totalSyp),
          detail: payment == null
              ? null
              : '${paymentMethodLabel(payment.method)} • '
                    '${paymentStatusLabel(payment.status)}',
        ),
        BookingStatusBadge(booking: booking),
        BoraqRowAction(
          key: ValueKey('details-${booking.reference}'),
          icon: Icons.visibility_outlined,
          tooltip: 'تفاصيل الحجز ${booking.reference}',
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => BookingDetailsDialog(booking: booking),
          ),
        ),
      ],
    );
  }
}
