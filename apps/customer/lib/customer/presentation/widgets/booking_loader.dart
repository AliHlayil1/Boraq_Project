import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';

import '../../domain/customer_trip.dart';
import '../customer_providers.dart';

/// The customer's booking with [id], or null while it is not loaded.
CustomerBooking? watchBooking(WidgetRef ref, String id) => ref
    .watch(customerBookingsProvider)
    .value
    ?.where((booking) => booking.id == id)
    .firstOrNull;

/// Builds the content for one of the customer's bookings.
class BookingLoader extends ConsumerWidget {
  const BookingLoader({super.key, required this.id, required this.builder});

  final String id;
  final Widget Function(CustomerBooking booking) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BoraqAsyncView(
      value: ref.watch(customerBookingsProvider),
      onRetry: () => ref.invalidate(customerBookingsProvider),
      builder: (bookings) {
        final booking = bookings
            .where((booking) => booking.id == id)
            .firstOrNull;
        return booking == null
            ? const BoraqEmptyState(
                icon: Icons.confirmation_number_outlined,
                title: 'لم نجد هذا الحجز',
                message: 'تجد جميع حجوزاتك في صفحة «حجوزاتي».',
              )
            : builder(booking);
      },
    );
  }
}
