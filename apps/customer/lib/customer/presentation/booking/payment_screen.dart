import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/forms/form_submission.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_badge.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_icon_tile.dart';
import 'package:boraq_shared/core/widgets/boraq_note.dart';

import '../../domain/customer_trip.dart';
import '../customer_messages.dart';
import '../customer_providers.dart';
import '../customer_router.dart';
import '../widgets/booking_loader.dart';
import '../widgets/unavailable_feature.dart';
import 'booking_step_page.dart';

/// Simulates the payment of a booking that already holds its seats.
class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen>
    with FormSubmission<PaymentScreen> {
  /// Whether the last simulated payment was declined.
  var _wasDeclined = false;

  @override
  String describeFailure(Object error) => describeCustomerFailure(error);

  Future<void> _pay({required bool succeeds}) async {
    setState(() => _wasDeclined = false);
    final isSaved = await submit(
      () => ref
          .read(customerBookingsProvider.notifier)
          .pay(widget.bookingId, succeeds: succeeds),
    );
    if (!isSaved || !mounted) return;
    if (succeeds) {
      context.pushReplacement(CustomerPaths.booked(widget.bookingId));
    } else {
      setState(() => _wasDeclined = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = watchBooking(ref, widget.bookingId);
    final canPay = booking?.canBePaid ?? false;
    return PopScope(
      canPop: !isBusy,
      child: BookingStepPage(
        step: 4,
        title: 'الدفع عبر ShamCash',
        subtitle: booking == null
            ? null
            : BoraqFormat.ltr(booking.booking.reference),
        bottom: !canPay
            ? null
            : Column(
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
                  FilledButton(
                    key: const ValueKey('pay'),
                    onPressed: isBusy ? null : () => _pay(succeeds: true),
                    child: Text(
                      isBusy ? 'جاري المعالجة...' : 'تأكيد الدفع التجريبي',
                    ),
                  ),
                  OutlinedButton(
                    key: const ValueKey('pay-fails'),
                    onPressed: isBusy ? null : () => _pay(succeeds: false),
                    child: const Text('محاكاة فشل الدفع'),
                  ),
                ],
              ),
        children: [BookingLoader(id: widget.bookingId, builder: _content)],
      ),
    );
  }

  Widget _content(CustomerBooking booking) {
    final trip = booking.trip.trip;
    final onNavy = BoraqText.bodyMd.on(BoraqColors.accentContainer);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.md,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: BoraqColors.primary,
            borderRadius: BoraqRadius.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: BoraqSpacing.xs,
            children: [
              Text('المبلغ المطلوب سداده', style: onNavy),
              Text(
                BoraqFormat.syp(booking.booking.totalSyp),
                style: BoraqText.displayMd.on(BoraqColors.onPrimary),
              ),
              Text(
                'من ${trip.origin} إلى ${trip.destination} • '
                'المقاعد: ${seatNumbers(booking.booking)}',
                style: onNavy,
              ),
            ],
          ),
        ),
        if (!booking.canBePaid)
          BoraqNote(
            text: booking.booking.isPaid
                ? 'تم دفع هذا الحجز.'
                : 'لم يعد دفع هذا الحجز ممكناً من التطبيق.',
          )
        else ...[
          if (_wasDeclined)
            const BoraqNote(
              title: 'تعذّر إتمام الدفع',
              text: 'لم يُسجّل أي مبلغ. مقاعدك ما زالت محجوزة، حاول مجدداً.',
              tone: BoraqTone.error,
              icon: Icons.error_outline,
            ),
          BoraqCard(
            padding: const EdgeInsets.all(BoraqSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Row(
                  spacing: 12,
                  children: [
                    const BoraqIconTile(
                      icon: Icons.account_balance_wallet_outlined,
                      background: BoraqColors.accentContainer,
                      foreground: BoraqColors.onAccentContainer,
                    ),
                    Expanded(
                      child: Text(
                        'شام كاش (ShamCash)',
                        style: BoraqText.titleMd.on(BoraqColors.onSurface),
                      ),
                    ),
                    const BoraqBadge(label: 'تجريبي', tone: BoraqTone.warning),
                  ],
                ),
                const UnavailableNote(UnavailableFeature.realPayment),
              ],
            ),
          ),
          const BoraqNote(
            text:
                'مقاعدك محجوزة الآن. يمكنك المغادرة وإكمال الدفع لاحقاً من '
                '«حجوزاتي».',
            tone: BoraqTone.info,
          ),
        ],
      ],
    );
  }
}
