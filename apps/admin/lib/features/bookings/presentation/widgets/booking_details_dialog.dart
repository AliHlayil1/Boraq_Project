import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/forms/form_submission.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_badge.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_card_grid.dart';
import 'package:boraq_shared/core/widgets/boraq_dialog.dart';
import 'package:boraq_shared/core/widgets/boraq_fact.dart';
import 'package:boraq_shared/core/widgets/boraq_notice.dart';
import 'package:boraq_shared/core/widgets/boraq_qr_code.dart';
import 'package:boraq_shared/core/widgets/boraq_row_action.dart';
import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_shared/features/bookings/presentation/booking_labels.dart';

import '../bookings_providers.dart';
import 'reject_booking_dialog.dart';
import 'seat_picker.dart';

/// Shows a booking with its passengers, payments and ticket, and offers the
/// decisions that its state allows.
class BookingDetailsDialog extends ConsumerStatefulWidget {
  const BookingDetailsDialog({super.key, required this.booking});

  final Booking booking;

  @override
  ConsumerState<BookingDetailsDialog> createState() =>
      _BookingDetailsDialogState();
}

class _BookingDetailsDialogState extends ConsumerState<BookingDetailsDialog>
    with FormSubmission<BookingDetailsDialog> {
  late var _booking = widget.booking;

  BookingsController get _bookings => ref.read(bookingsProvider.notifier);

  @override
  String describeFailure(Object error) => describeBookingFailure(error);

  Future<void> _run(Future<void> Function() action, String notice) async {
    final isSaved = await submit(action);
    if (isSaved && mounted) showBoraqNotice(context, notice);
  }

  Future<void> _reject() async {
    final isSaved = await showDialog<bool>(
      context: context,
      builder: (_) => RejectBookingDialog(
        booking: _booking,
        onSubmit: (reason) => _bookings.reject(_booking, reason),
      ),
    );
    if (isSaved == true && mounted) showBoraqNotice(context, 'تم رفض الحجز');
  }

  Future<void> _changeSeat(BookingPassenger passenger) async {
    final isSaved = await showDialog<bool>(
      context: context,
      builder: (_) => ChangeSeatDialog(
        tripId: _booking.trip.id,
        passenger: passenger,
        onSubmit: (seat) => _bookings.changeSeat(passenger, seat),
      ),
    );
    if (isSaved == true && mounted) showBoraqNotice(context, 'تم تغيير المقعد');
  }

  @override
  Widget build(BuildContext context) {
    final overview = ref.watch(bookingsProvider).value;
    // Follows the booking as it changes, and keeps showing one that has left
    // the chosen period.
    _booking =
        overview?.bookings.where((it) => it.id == _booking.id).firstOrNull ??
        _booking;
    final booking = _booking;
    final canReview = ref.watch(sessionProvider)?.canReviewBookings ?? false;
    final canChangeSeats =
        overview != null && booking.canChangeSeats(overview.generatedAt);
    final note = BoraqText.bodySm.on(BoraqColors.onSurfaceVariant);

    return BoraqDialog(
      title: 'الحجز ${BoraqFormat.ltr(booking.reference)}',
      badge: BookingStatusBadge(booking: booking),
      onClose: isBusy ? null : () => Navigator.pop(context),
      maxWidth: 640,
      children: [
        BoraqCardGrid(
          columnsFor: (width) => width >= 440 ? 3 : 2,
          children: [
            for (final (label, value) in [
              ('المسار', booking.trip.route),
              ('الانطلاق', BoraqFormat.dateAndTime(booking.trip.departureAt)),
              ('رقم الرحلة', BoraqFormat.ltr(booking.trip.reference)),
              ('مصدر الحجز', bookingSourceLabel(booking.source)),
              ('تاريخ الحجز', BoraqFormat.dateAndTime(booking.createdAt)),
              ('الإجمالي', BoraqFormat.syp(booking.totalSyp)),
            ])
              BoraqFact(
                label: label,
                value: value,
                style: BoraqText.labelLg.on(BoraqColors.onSurface),
              ),
          ],
        ),
        if (booking.rejectionReason case final reason?)
          Text(
            'سبب الرفض: $reason',
            style: BoraqText.bodyMd.on(BoraqColors.error),
          ),
        const Divider(),
        const BoraqSectionTitle(title: 'المسافرون'),
        for (final passenger in booking.passengers)
          _PassengerLine(
            passenger: passenger,
            onChangeSeat: canChangeSeats && !passenger.isBoarded && !isBusy
                ? () => _changeSeat(passenger)
                : null,
          ),
        const Divider(),
        const BoraqSectionTitle(title: 'الدفعات'),
        for (final payment in booking.payments) _PaymentLine(payment: payment),
        if (booking.hasValidTicket) ...[
          const Divider(),
          const BoraqSectionTitle(
            title: 'تذكرة الحجز',
            subtitle: 'رمز واحد لكل المسافرين، يمسحه المعاون عند الصعود.',
          ),
          Center(
            child: BoraqQrCode(
              key: const ValueKey('booking-ticket'),
              data: booking.ticketToken,
              semanticLabel: 'رمز تذكرة الحجز ${booking.reference}',
            ),
          ),
        ],
        if (booking.hasCancellationRequest) ...[
          const Divider(),
          const BoraqSectionTitle(title: 'طلب العميل إلغاء الحجز'),
          Text(
            booking.canApproveCancellation
                ? booking.isPaid
                      ? 'الموافقة تلغي الحجز وتحرّر مقاعده دون إعادة المبلغ.'
                      : 'الموافقة تلغي الحجز وتحرّر مقاعده.'
                : 'الحجز مدفوع وقيد المراجعة. ارفضه ليُعاد المبلغ إلى العميل.',
            style: note,
          ),
          if (canReview)
            _Actions(
              children: [
                OutlinedButton(
                  key: const ValueKey('decline-cancellation'),
                  onPressed: isBusy
                      ? null
                      : () => _run(
                          () => _bookings.resolveCancellation(
                            booking,
                            approve: false,
                          ),
                          'تم الإبقاء على الحجز',
                        ),
                  child: const Text('رفض الطلب والإبقاء على الحجز'),
                ),
                if (booking.canApproveCancellation)
                  FilledButton(
                    key: const ValueKey('approve-cancellation'),
                    onPressed: isBusy
                        ? null
                        : () => _run(
                            () => _bookings.resolveCancellation(
                              booking,
                              approve: true,
                            ),
                            'تم إلغاء الحجز',
                          ),
                    style: FilledButton.styleFrom(
                      backgroundColor: BoraqColors.error,
                    ),
                    child: const Text('الموافقة على الإلغاء'),
                  ),
              ],
            ),
        ],
        if (booking.canBePaidAtOffice) ...[
          const Divider(),
          const BoraqSectionTitle(
            title: 'الدفع الإلكتروني',
            subtitle: 'بوابة تجريبية: اختر نتيجة الدفع. النجاح يؤكد الحجز.',
          ),
          _Actions(
            children: [
              OutlinedButton(
                key: const ValueKey('payment-fails'),
                onPressed: isBusy
                    ? null
                    : () => _run(
                        () => _bookings.pay(booking, succeeds: false),
                        'لم تكتمل عملية الدفع',
                      ),
                child: const Text('محاكاة فشل الدفع'),
              ),
              FilledButton(
                key: const ValueKey('payment-succeeds'),
                onPressed: isBusy
                    ? null
                    : () => _run(
                        () => _bookings.pay(booking, succeeds: true),
                        'تم الدفع وتأكيد الحجز',
                      ),
                child: const Text('محاكاة نجاح الدفع'),
              ),
            ],
          ),
        ],
        if (failure case final failure?)
          Text(failure, style: BoraqText.bodySm.on(BoraqColors.error)),
        if (canReview && booking.canBeRejected) ...[
          const Divider(),
          if (!booking.isPaid)
            Text('يمكن تأكيد الحجز بعد أن يُدفع.', style: note),
          _Actions(
            children: [
              OutlinedButton(
                key: const ValueKey('reject-booking'),
                onPressed: isBusy ? null : _reject,
                style: OutlinedButton.styleFrom(
                  foregroundColor: BoraqColors.error,
                ),
                child: const Text('رفض الحجز'),
              ),
              if (booking.canBeConfirmed)
                FilledButton(
                  key: const ValueKey('confirm-booking'),
                  onPressed: isBusy
                      ? null
                      : () => _run(
                          () => _bookings.confirm(booking),
                          'تم تأكيد الحجز',
                        ),
                  child: const Text('تأكيد الحجز'),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// The booking's status, or that its customer asks to cancel it.
class BookingStatusBadge extends StatelessWidget {
  const BookingStatusBadge({super.key, required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    return BoraqBadge(
      label: booking.hasCancellationRequest
          ? 'طلب إلغاء'
          : bookingStatusLabel(booking.status),
      tone: booking.hasCancellationRequest
          ? BoraqTone.warning
          : bookingStatusTone(booking.status),
      showDot: true,
      verticalPadding: 4,
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.end,
    spacing: BoraqSpacing.sm,
    runSpacing: BoraqSpacing.sm,
    children: children,
  );
}

class _PassengerLine extends StatelessWidget {
  const _PassengerLine({required this.passenger, required this.onChangeSeat});

  final BookingPassenger passenger;

  /// Null when the seat cannot be changed here.
  final VoidCallback? onChangeSeat;

  @override
  Widget build(BuildContext context) {
    final seat = passenger.seatNumber;
    return Row(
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
                'هاتف ${BoraqFormat.ltr(passenger.phone)} • '
                'الرقم الوطني ${BoraqFormat.ltr(passenger.nationalId)}',
                style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
              ),
            ],
          ),
        ),
        if (passenger.isBoarded)
          const BoraqBadge(label: 'صعد', tone: BoraqTone.accent),
        Text(
          seat == null ? 'بلا مقعد' : 'المقعد $seat',
          style: BoraqText.labelLg.on(BoraqColors.primary),
        ),
        if (onChangeSeat != null)
          BoraqRowAction(
            key: ValueKey('change-seat-${passenger.id}'),
            icon: Icons.event_seat_outlined,
            tooltip: 'تغيير مقعد ${passenger.name}',
            onPressed: onChangeSeat,
          ),
      ],
    );
  }
}

class _PaymentLine extends StatelessWidget {
  const _PaymentLine({required this.payment});

  final Payment payment;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: BoraqSpacing.sm,
      children: [
        Expanded(
          child: Text(
            '${paymentMethodLabel(payment.method)} • '
            '${BoraqFormat.dateAndTime(payment.updatedAt)}',
            style: BoraqText.bodyMd.on(BoraqColors.onSurface),
          ),
        ),
        Text(
          BoraqFormat.syp(payment.amountSyp),
          style: BoraqText.labelLg.on(BoraqColors.onSurface),
        ),
        BoraqBadge(
          label: paymentStatusLabel(payment.status),
          tone: paymentStatusTone(payment.status),
        ),
      ],
    );
  }
}
