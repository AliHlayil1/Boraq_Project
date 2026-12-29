import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/forms/form_submission.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_seat_map.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';

import '../customer_messages.dart';
import '../customer_providers.dart';
import 'booking_loader.dart';
import 'seat_legend.dart';

/// Moves a passenger to another free seat. Closes with true once saved.
class ChangeSeatSheet extends ConsumerStatefulWidget {
  const ChangeSeatSheet({
    super.key,
    required this.bookingId,
    required this.passenger,
  });

  final String bookingId;
  final BookingPassenger passenger;

  @override
  ConsumerState<ChangeSeatSheet> createState() => _ChangeSeatSheetState();
}

class _ChangeSeatSheetState extends ConsumerState<ChangeSeatSheet>
    with FormSubmission<ChangeSeatSheet> {
  String? _seat;

  @override
  String describeFailure(Object error) => describeCustomerFailure(error);

  Future<void> _submit(String seat) async {
    final bookings = ref.read(customerBookingsProvider.notifier);
    final isSaved = await submit(
      () => bookings.changeSeat(widget.passenger.id, seat),
    );
    if (!mounted) return;
    if (isSaved) {
      Navigator.pop(context, true);
    } else {
      // Someone else may have just taken it.
      setState(() => _seat = null);
      await bookings.reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final seat = _seat;
    final trip = watchBooking(ref, widget.bookingId)?.trip;
    return PopScope(
      canPop: !isBusy,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              'تغيير مقعد ${widget.passenger.name}',
              style: BoraqText.titleLg.on(BoraqColors.onSurface),
            ),
            Text(
              'المقعد الحالي: ${widget.passenger.seatNumber ?? '-'}'
              '${seat == null ? '' : ' • المقعد الجديد: $seat'}',
              style: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
            ),
            const SeatLegend(),
            if (trip != null)
              Flexible(
                child: SingleChildScrollView(
                  child: Center(
                    child: BoraqSeatMap(
                      layout: trip.seats.layout,
                      taken: trip.seats.taken,
                      picked: {?seat},
                      onPickSeat: isBusy
                          ? null
                          : (seat) => setState(() => _seat = seat.number),
                    ),
                  ),
                ),
              ),
            if (failure case final failure?)
              Semantics(
                liveRegion: true,
                child: Text(
                  failure,
                  style: BoraqText.bodySm.on(BoraqColors.error),
                ),
              ),
            FilledButton(
              key: const ValueKey('submit-seat'),
              onPressed: seat == null || isBusy ? null : () => _submit(seat),
              child: Text(isBusy ? 'جاري الحفظ...' : 'حفظ المقعد'),
            ),
          ],
        ),
      ),
    );
  }
}
