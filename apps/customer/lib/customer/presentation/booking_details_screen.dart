import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_badge.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_mobile_page.dart';
import 'package:boraq_shared/core/widgets/boraq_note.dart';
import 'package:boraq_shared/core/widgets/boraq_notice.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_shared/features/bookings/presentation/booking_labels.dart';

import '../domain/customer_trip.dart';
import 'customer_providers.dart';
import 'customer_router.dart';
import 'widgets/booking_card.dart';
import 'widgets/booking_loader.dart';
import 'widgets/change_seat_sheet.dart';
import 'widgets/fresh_bookings.dart';
import 'widgets/rest_stops_card.dart';
import 'widgets/trip_card.dart';
import 'widgets/unavailable_feature.dart';

class BookingDetailsScreen extends ConsumerStatefulWidget {
  const BookingDetailsScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  ConsumerState<BookingDetailsScreen> createState() =>
      _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends ConsumerState<BookingDetailsScreen>
    with FreshBookings {
  Future<void> _changeSeat(
    CustomerBooking booking,
    BookingPassenger passenger,
  ) async {
    final isSaved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) =>
          ChangeSeatSheet(bookingId: booking.id, passenger: passenger),
    );
    if (isSaved == true && mounted) showBoraqNotice(context, 'تم تغيير المقعد');
  }

  @override
  Widget build(BuildContext context) {
    final booking = watchBooking(ref, widget.bookingId);
    return BoraqMobilePage(
      title: 'تفاصيل الحجز',
      subtitle: booking == null
          ? null
          : BoraqFormat.ltr(booking.booking.reference),
      onRefresh: ref.read(customerBookingsProvider.notifier).reload,
      children: [BookingLoader(id: widget.bookingId, builder: _content)],
    );
  }

  /// What the customer should know first about where the booking stands.
  Widget? _message(CustomerBooking booking) {
    final record = booking.booking;
    final isRefunded = record.lastPayment?.status == PaymentStatus.refunded;
    final refund = isRefunded ? ' أُعيد المبلغ المدفوع كاملاً.' : '';
    return switch (record.status) {
      BookingStatus.rejected => BoraqNote(
        title: 'رفضت الشركة هذا الحجز',
        text: 'السبب: ${record.rejectionReason ?? '-'}.$refund',
        tone: BoraqTone.error,
      ),
      BookingStatus.cancelled => BoraqNote(
        title: 'هذا الحجز ملغى',
        text: 'تذكرته لم تعد صالحة.$refund',
        tone: BoraqTone.error,
      ),
      _ when record.hasCancellationRequest => const BoraqNote(
        title: 'طلب الإلغاء قيد المراجعة',
        text: 'يبقى الحجز قائماً إلى أن توافق الشركة على طلبك.',
        tone: BoraqTone.warning,
      ),
      BookingStatus.pending when record.isPaid => const BoraqNote(
        title: 'بانتظار تأكيد الشركة',
        text: 'يصلك إشعار داخل التطبيق عند تأكيد الحجز أو رفضه.',
        tone: BoraqTone.warning,
      ),
      BookingStatus.pending when booking.canBePaid => const BoraqNote(
        title: 'لم يكتمل الدفع',
        text: 'مقاعدك محجوزة. أكمل الدفع لتراجع الشركة حجزك.',
        tone: BoraqTone.warning,
      ),
      _ => null,
    };
  }

  Widget _content(CustomerBooking booking) {
    final now = ref.watch(clockProvider)();
    final trip = booking.trip;
    final record = booking.booking;
    final payment = record.lastPayment;
    final stops = ref.watch(restStopsProvider(trip.id)).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.md,
      children: [
        ?_message(booking),
        BoraqCard(
          padding: const EdgeInsets.all(BoraqSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text(
                trip.companyName,
                style: BoraqText.titleMd.on(BoraqColors.primary),
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: BookingStateBadge(booking: booking),
              ),
              const Divider(),
              TripTimes(trip: trip),
              const Divider(),
              FactLine(
                label: 'تاريخ السفر',
                value: BoraqFormat.longDate(trip.trip.departureAt),
              ),
              FactLine(label: 'الحافلة', value: trip.busLabel),
              if (trip.companyPhone case final phone?)
                FactLine(label: 'هاتف الشركة', value: BoraqFormat.ltr(phone)),
            ],
          ),
        ),
        if (booking.canBePaid)
          FilledButton(
            key: const ValueKey('complete-payment'),
            onPressed: () => context.push(CustomerPaths.pay(booking.id)),
            child: const Text('إكمال الدفع'),
          ),
        if (record.hasValidTicket) ...[
          FilledButton.icon(
            key: const ValueKey('open-ticket'),
            onPressed: () => context.push(CustomerPaths.ticket(booking.id)),
            icon: const Icon(Icons.qr_code_2, size: 20),
            label: const Text('عرض التذكرة (QR)'),
          ),
          OutlinedButton.icon(
            key: const ValueKey('track'),
            onPressed: () =>
                showUnavailable(context, UnavailableFeature.liveTracking),
            icon: const Icon(Icons.location_on_outlined, size: 20),
            label: const Text('التتبع المباشر للحافلة'),
          ),
        ],
        BoraqCard(
          padding: const EdgeInsets.all(BoraqSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              const BoraqSectionTitle(title: 'المسافرون'),
              for (final (index, passenger) in record.passengers.indexed) ...[
                if (index > 0) const Divider(),
                Row(
                  spacing: BoraqSpacing.sm,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            passenger.name,
                            style: BoraqText.labelLg.on(BoraqColors.onSurface),
                          ),
                          Text(
                            passenger.seatNumber == null
                                ? 'دون مقعد'
                                : 'مقعد ${passenger.seatNumber}',
                            style: BoraqText.bodySm.on(
                              BoraqColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (booking.canChangeSeats(now) && !passenger.isBoarded)
                      OutlinedButton(
                        key: ValueKey('change-seat-${passenger.id}'),
                        onPressed: () => _changeSeat(booking, passenger),
                        child: const Text('تغيير المقعد'),
                      ),
                  ],
                ),
              ],
              if (booking.canChangeSeats(now))
                const UnavailableNote(UnavailableFeature.passengerEditing),
            ],
          ),
        ),
        BoraqCard(
          padding: const EdgeInsets.all(BoraqSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              const BoraqSectionTitle(title: 'معلومات الدفع'),
              if (payment != null) ...[
                FactLine(
                  label: 'طريقة الدفع',
                  value: switch (payment.method) {
                    PaymentMethod.cash => 'نقدي في المكتب',
                    PaymentMethod.electronic => 'إلكتروني (تجريبي)',
                  },
                ),
                FactLine(
                  label: 'حالة الدفع',
                  value: paymentStatusLabel(payment.status),
                ),
              ],
              FactLine(
                label: 'المبلغ الإجمالي',
                value: BoraqFormat.syp(record.totalSyp),
                isStrong: true,
              ),
            ],
          ),
        ),
        if (stops != null) RestStopsCard(stops: stops),
        if (booking.canRequestCancellation)
          OutlinedButton.icon(
            key: const ValueKey('request-cancellation'),
            onPressed: () => context.push(CustomerPaths.cancel(booking.id)),
            style: OutlinedButton.styleFrom(
              foregroundColor: BoraqColors.error,
              side: const BorderSide(color: BoraqColors.error),
            ),
            icon: const Icon(Icons.cancel_outlined, size: 20),
            label: const Text('طلب إلغاء الحجز'),
          ),
      ],
    );
  }
}
