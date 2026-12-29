import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_mobile_page.dart';
import 'package:boraq_shared/core/widgets/boraq_note.dart';

import '../customer_messages.dart';
import '../customer_router.dart';
import '../widgets/booking_card.dart';
import '../widgets/booking_loader.dart';
import '../widgets/trip_card.dart';

/// What happens next, right after paying.
class BookingResultScreen extends ConsumerWidget {
  const BookingResultScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BoraqMobilePage(
      title: 'نتيجة الحجز',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: BoraqSpacing.sm,
        children: [
          FilledButton(
            key: const ValueKey('to-bookings'),
            onPressed: () => context.go(CustomerPaths.bookings),
            child: const Text('الانتقال إلى حجوزاتي'),
          ),
          OutlinedButton(
            onPressed: () => context.go(CustomerPaths.home),
            child: const Text('العودة إلى الرئيسية'),
          ),
        ],
      ),
      children: [
        BookingLoader(
          id: bookingId,
          builder: (booking) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: BoraqSpacing.md,
            children: [
              BoraqCard(
                child: Column(
                  spacing: 12,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: const BoxDecoration(
                        color: BoraqColors.warningContainer,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.hourglass_top,
                        size: 36,
                        color: BoraqColors.warning,
                      ),
                    ),
                    BookingStateBadge(booking: booking),
                    Text(
                      'تم استلام طلب الحجز',
                      textAlign: TextAlign.center,
                      style: BoraqText.headlineMd.on(BoraqColors.onSurface),
                    ),
                    Text(
                      'أُرسل حجزك إلى ${booking.trip.companyName} للمراجعة. '
                      'يصلك إشعار داخل التطبيق عند تأكيده أو رفضه.',
                      textAlign: TextAlign.center,
                      style: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
                    ),
                    const Divider(),
                    FactLine(
                      label: 'رقم الحجز',
                      value: BoraqFormat.ltr(booking.booking.reference),
                    ),
                    FactLine(
                      label: 'المسار',
                      value:
                          'من ${booking.trip.trip.origin} إلى '
                          '${booking.trip.trip.destination}',
                    ),
                    FactLine(
                      label: 'المقاعد',
                      value: seatNumbers(booking.booking),
                    ),
                    FactLine(
                      label: 'الدفع التجريبي',
                      value: booking.booking.isPaid
                          ? 'مكتمل (${BoraqFormat.syp(booking.booking.totalSyp)})'
                          : 'لم يكتمل',
                    ),
                  ],
                ),
              ),
              const BoraqNote(
                text: 'تظهر التذكرة ورمز QR في «تذاكري» بعد أن تؤكد الشركة الحجز.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}
