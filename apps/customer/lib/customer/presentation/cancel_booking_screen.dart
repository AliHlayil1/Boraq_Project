import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/forms/form_submission.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_badge.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_mobile_page.dart';
import 'package:boraq_shared/core/widgets/boraq_note.dart';
import 'package:boraq_shared/core/widgets/boraq_notice.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';

import '../domain/customer_trip.dart';
import 'customer_messages.dart';
import 'customer_providers.dart';
import 'widgets/booking_loader.dart';
import 'widgets/trip_card.dart';
import 'widgets/unavailable_feature.dart';

/// Asks the company to cancel. What happens to the money is said first.
class CancelBookingScreen extends ConsumerStatefulWidget {
  const CancelBookingScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  ConsumerState<CancelBookingScreen> createState() =>
      _CancelBookingScreenState();
}

class _CancelBookingScreenState extends ConsumerState<CancelBookingScreen>
    with FormSubmission<CancelBookingScreen> {
  @override
  String describeFailure(Object error) => describeCustomerFailure(error);

  Future<void> _submit() async {
    final isSaved = await submit(
      () => ref
          .read(customerBookingsProvider.notifier)
          .requestCancellation(widget.bookingId),
    );
    if (!isSaved || !mounted) return;
    showBoraqNotice(context, 'أُرسل طلب الإلغاء إلى الشركة');
    context.pop();
  }

  static Widget _refundNote(Booking booking) => switch (booking.status) {
    BookingStatus.confirmed => const UnavailableNote(
      UnavailableFeature.confirmedRefund,
    ),
    // Only a rejection refunds, which is how the company answers these.
    _ when booking.isPaid => const BoraqNote(
      text:
          'لم تؤكد الشركة حجزك بعد. إذا رفضته يُعاد إليك المبلغ المدفوع '
          'كاملاً.',
    ),
    _ => const BoraqNote(text: 'لم تدفع هذا الحجز بعد، فلا مبلغ لاسترداده.'),
  };

  @override
  Widget build(BuildContext context) {
    final booking = watchBooking(ref, widget.bookingId);
    final canRequest = booking?.canRequestCancellation ?? false;
    return PopScope(
      canPop: !isBusy,
      child: BoraqMobilePage(
        title: 'طلب إلغاء الحجز',
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: BoraqSpacing.sm,
          children: [
            if (failure case final failure?)
              Semantics(
                liveRegion: true,
                child: Text(
                  failure,
                  style: BoraqText.bodySm.on(BoraqColors.error),
                ),
              ),
            if (canRequest)
              FilledButton(
                key: const ValueKey('confirm-cancellation'),
                onPressed: isBusy ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: BoraqColors.error,
                  foregroundColor: BoraqColors.onPrimary,
                ),
                child: Text(isBusy ? 'جاري الإرسال...' : 'إرسال طلب الإلغاء'),
              ),
            OutlinedButton(
              onPressed: isBusy ? null : context.pop,
              child: const Text('الاحتفاظ بالحجز'),
            ),
          ],
        ),
        children: [BookingLoader(id: widget.bookingId, builder: _content)],
      ),
    );
  }

  Widget _content(CustomerBooking booking) {
    final record = booking.booking;
    final trip = booking.trip.trip;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.md,
      children: [
        if (!booking.canRequestCancellation)
          const BoraqNote(text: 'لا يمكن طلب إلغاء هذا الحجز الآن.')
        else ...[
          const BoraqNote(
            title: 'هل تريد طلب إلغاء هذا الحجز؟',
            text:
                'يصل الطلب إلى الشركة ولا يُلغى الحجز قبل موافقتها. عند الإلغاء '
                'تُحرر المقاعد وتبطل التذكرة.',
            tone: BoraqTone.error,
            icon: Icons.warning_amber_outlined,
          ),
          _refundNote(record),
        ],
        BoraqCard(
          padding: const EdgeInsets.all(BoraqSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              const BoraqSectionTitle(title: 'تفاصيل الحجز'),
              FactLine(
                label: 'رقم الحجز',
                value: BoraqFormat.ltr(record.reference),
              ),
              FactLine(
                label: 'المسار',
                value: 'من ${trip.origin} إلى ${trip.destination}',
              ),
              FactLine(
                label: 'موعد الرحلة',
                value: BoraqFormat.dateAndTime(trip.departureAt),
              ),
              FactLine(label: 'المقاعد', value: seatNumbers(record)),
              FactLine(
                label: 'المبلغ المدفوع',
                value: BoraqFormat.syp(record.isPaid ? record.totalSyp : 0),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
