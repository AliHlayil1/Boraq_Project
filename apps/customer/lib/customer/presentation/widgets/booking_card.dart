import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_badge.dart';
import 'package:boraq_shared/core/widgets/boraq_route_label.dart';

import '../../domain/customer_trip.dart';
import '../customer_messages.dart';
import '../customer_router.dart';
import 'trip_card.dart';
import 'unavailable_feature.dart';

class BookingStateBadge extends StatelessWidget {
  const BookingStateBadge({super.key, required this.booking});

  final CustomerBooking booking;

  @override
  Widget build(BuildContext context) {
    final (label, tone) = customerBookingState(booking);
    return BoraqBadge(label: label, tone: tone);
  }
}

/// One of the customer's bookings; pressing it opens its details.
class BookingCard extends StatelessWidget {
  const BookingCard({super.key, required this.booking});

  final CustomerBooking booking;

  @override
  Widget build(BuildContext context) {
    final trip = booking.trip.trip;
    final record = booking.booking;
    final seats = seatNumbers(record);
    final hasTicket = record.hasValidTicket;
    final muted = BoraqText.bodySm.on(BoraqColors.onSurfaceVariant);
    return TappableCard(
      key: ValueKey('booking-${booking.id}'),
      onTap: () => context.push(CustomerPaths.booking(booking.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: BoraqSpacing.sm,
        children: [
          Row(
            spacing: BoraqSpacing.sm,
            children: [
              Text(
                BoraqFormat.ltr(record.reference),
                style: BoraqText.monoMd.on(BoraqColors.primary),
              ),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: BookingStateBadge(booking: booking),
                ),
              ),
            ],
          ),
          Row(
            spacing: BoraqSpacing.sm,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: BoraqRouteLabel(
                    origin: trip.origin,
                    destination: trip.destination,
                  ),
                ),
              ),
              Text(
                BoraqFormat.time(trip.departureAt),
                style: BoraqText.titleMd.on(BoraqColors.onSurface),
              ),
            ],
          ),
          Text(
            [
              BoraqFormat.longDate(trip.departureAt),
              if (seats.isEmpty)
                BoraqFormat.passengers(record.passengers.length)
              else
                'المقاعد: $seats',
            ].join(' • '),
            style: muted,
          ),
          Text(
            '${booking.trip.companyName} • ${BoraqFormat.syp(record.totalSyp)}',
            style: muted,
          ),
          if (booking.canBePaid || hasTicket) ...[
            const Divider(),
            Row(
              spacing: BoraqSpacing.sm,
              children: [
                if (booking.canBePaid)
                  Expanded(
                    child: FilledButton(
                      key: ValueKey('pay-${booking.id}'),
                      onPressed: () =>
                          context.push(CustomerPaths.pay(booking.id)),
                      child: const Text('إكمال الدفع'),
                    ),
                  ),
                if (hasTicket) ...[
                  Expanded(
                    child: FilledButton.icon(
                      key: ValueKey('ticket-${booking.id}'),
                      onPressed: () =>
                          context.push(CustomerPaths.ticket(booking.id)),
                      icon: const Icon(Icons.qr_code_2, size: 20),
                      label: const Text('التذكرة'),
                    ),
                  ),
                  Expanded(
                    child: OutlinedButton(
                      key: ValueKey('track-${booking.id}'),
                      onPressed: () => showUnavailable(
                        context,
                        UnavailableFeature.liveTracking,
                      ),
                      child: const Text(
                        'تتبع الحافلة',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
