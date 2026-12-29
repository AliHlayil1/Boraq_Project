import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_mobile_page.dart';
import 'package:boraq_shared/core/widgets/boraq_note.dart';
import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';

import '../domain/customer_trip.dart';
import 'customer_providers.dart';
import 'widgets/booking_loader.dart';
import 'widgets/fresh_bookings.dart';
import 'widgets/sign_in_prompt.dart';
import 'widgets/ticket_card.dart';
import 'widgets/unavailable_feature.dart';

/// The tickets of the coming confirmed bookings.
class TicketsScreen extends ConsumerStatefulWidget {
  const TicketsScreen({super.key});

  @override
  ConsumerState<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends ConsumerState<TicketsScreen>
    with FreshBookings {
  @override
  Widget build(BuildContext context) {
    if (ref.watch(sessionProvider) == null) {
      return const BoraqMobilePage(
        title: 'التذاكر الرقمية',
        children: [
          SignInPrompt(
            icon: Icons.qr_code_2,
            message: 'تظهر هنا تذاكر حجوزاتك المؤكدة بعد تسجيل الدخول.',
          ),
        ],
      );
    }
    final now = ref.watch(clockProvider)();
    return BoraqMobilePage(
      title: 'التذاكر الرقمية',
      onRefresh: ref.read(customerBookingsProvider.notifier).reload,
      children: [
        BoraqAsyncView(
          value: ref.watch(customerBookingsProvider),
          onRetry: () => ref.invalidate(customerBookingsProvider),
          builder: (bookings) {
            final upcoming = upcomingBookings(bookings, now);
            final tickets = [
              for (final booking in upcoming)
                if (booking.booking.hasValidTicket) booking,
            ];
            final waiting = upcoming.length - tickets.length;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: BoraqSpacing.md,
              children: [
                if (tickets.isEmpty)
                  const BoraqCard(
                    padding: EdgeInsets.zero,
                    child: BoraqEmptyState(
                      icon: Icons.qr_code_2,
                      title: 'لا توجد تذاكر صالحة',
                      message: 'تظهر التذكرة هنا بعد أن تؤكد الشركة حجزك.',
                    ),
                  )
                else
                  const UnavailableNote(UnavailableFeature.passengerTickets),
                if (waiting > 0)
                  BoraqNote(
                    text:
                        'بانتظار الدفع أو تأكيد الشركة: '
                        '${BoraqFormat.bookings(waiting)}.',
                  ),
                for (final ticket in tickets) TicketCard(booking: ticket),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// The ticket of one booking.
class TicketScreen extends StatelessWidget {
  const TicketScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  Widget build(BuildContext context) {
    return BoraqMobilePage(
      title: 'التذكرة',
      children: [
        BookingLoader(
          id: bookingId,
          builder: (booking) => booking.booking.hasValidTicket
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: BoraqSpacing.md,
                  children: [
                    TicketCard(booking: booking),
                    const UnavailableNote(UnavailableFeature.passengerTickets),
                  ],
                )
              : const BoraqEmptyState(
                  icon: Icons.qr_code_2,
                  title: 'لا توجد تذكرة صالحة لهذا الحجز',
                  message:
                      'تصدر التذكرة بعد تأكيد الشركة، وتبطل إذا أُلغي '
                      'الحجز أو الرحلة.',
                ),
        ),
      ],
    );
  }
}
