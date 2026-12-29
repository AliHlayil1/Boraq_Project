import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_mobile_page.dart';
import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';

import '../domain/customer_trip.dart';
import 'customer_providers.dart';
import 'customer_router.dart';
import 'widgets/booking_card.dart';
import 'widgets/fresh_bookings.dart';
import 'widgets/sign_in_prompt.dart';

class BookingsScreen extends ConsumerStatefulWidget {
  const BookingsScreen({super.key});

  @override
  ConsumerState<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends ConsumerState<BookingsScreen>
    with FreshBookings {
  var _showsPast = false;

  @override
  Widget build(BuildContext context) {
    if (ref.watch(sessionProvider) == null) {
      return const BoraqMobilePage(
        title: 'حجوزاتي',
        children: [
          SignInPrompt(
            icon: Icons.confirmation_number_outlined,
            message: 'تظهر هنا حجوزاتك وحالتها بعد تسجيل الدخول.',
          ),
        ],
      );
    }
    final now = ref.watch(clockProvider)();
    return BoraqMobilePage(
      title: 'حجوزاتي',
      onRefresh: ref.read(customerBookingsProvider.notifier).reload,
      badge: TextButton.icon(
        key: const ValueKey('new-booking'),
        onPressed: () => context.go(CustomerPaths.home),
        icon: const Icon(Icons.add, size: 18),
        label: const Text('حجز جديد'),
      ),
      children: [
        SegmentedButton<bool>(
          key: const ValueKey('bookings-period'),
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: false, label: Text('القادمة')),
            ButtonSegment(value: true, label: Text('السابقة')),
          ],
          selected: {_showsPast},
          onSelectionChanged: (choice) =>
              setState(() => _showsPast = choice.single),
        ),
        BoraqAsyncView(
          value: ref.watch(customerBookingsProvider),
          onRetry: () => ref.invalidate(customerBookingsProvider),
          builder: (bookings) {
            final shown = _showsPast
                ? pastBookings(bookings, now)
                : upcomingBookings(bookings, now);
            return shown.isEmpty
                ? BoraqCard(
                    padding: EdgeInsets.zero,
                    child: BoraqEmptyState(
                      icon: Icons.confirmation_number_outlined,
                      title: _showsPast
                          ? 'لا توجد حجوزات سابقة'
                          : 'لا توجد حجوزات قادمة',
                      message: _showsPast
                          ? 'تظهر هنا الرحلات المنتهية والحجوزات الملغاة.'
                          : 'ابحث عن رحلة واحجز مقعدك لتظهر هنا.',
                    ),
                  )
                : Column(
                    spacing: BoraqSpacing.md,
                    children: [
                      for (final booking in shown)
                        BookingCard(booking: booking),
                    ],
                  );
          },
        ),
      ],
    );
  }
}
