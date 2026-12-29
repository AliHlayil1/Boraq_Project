import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/forms/form_submission.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_dialog.dart';
import 'package:boraq_shared/core/widgets/boraq_form_actions.dart';
import 'package:boraq_shared/core/widgets/boraq_seat_map.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_shared/features/bookings/presentation/booking_labels.dart';

import '../bookings_providers.dart';

/// The seat map of a trip, where the free seats can be chosen.
class SeatPicker extends ConsumerWidget {
  const SeatPicker({
    super.key,
    required this.tripId,
    required this.picked,
    required this.onPick,
  });

  final String tripId;
  final Set<String> picked;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = tripSeatsProvider(tripId);
    return BoraqAsyncView(
      value: ref.watch(provider),
      onRetry: () => ref.invalidate(provider),
      builder: (seats) => Column(
        spacing: BoraqSpacing.sm,
        children: [
          Text(
            'المقاعد الشاغرة: ${seats.freeCount} من '
            '${seats.layout.seats.length}. المقاعد الرمادية محجوزة.',
            style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
          ),
          BoraqSeatMap(
            layout: seats.layout,
            taken: seats.taken,
            picked: picked,
            onPickSeat: (seat) => onPick(seat.number),
          ),
        ],
      ),
    );
  }
}

/// Moves [passenger] to another free seat. Closes with true once saved.
class ChangeSeatDialog extends ConsumerStatefulWidget {
  const ChangeSeatDialog({
    super.key,
    required this.tripId,
    required this.passenger,
    required this.onSubmit,
  });

  final String tripId;
  final BookingPassenger passenger;
  final Future<void> Function(String seatNumber) onSubmit;

  @override
  ConsumerState<ChangeSeatDialog> createState() => _ChangeSeatDialogState();
}

class _ChangeSeatDialogState extends ConsumerState<ChangeSeatDialog>
    with FormSubmission<ChangeSeatDialog> {
  String? _seat;

  @override
  String describeFailure(Object error) => describeBookingFailure(error);

  Future<void> _submit(String seat) async {
    final isSaved = await submit(() => widget.onSubmit(seat));
    if (!mounted) return;
    if (isSaved) {
      Navigator.pop(context, true);
    } else {
      // Someone else may have just taken it.
      setState(() => _seat = null);
      ref.invalidate(tripSeatsProvider(widget.tripId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final seat = _seat;
    return BoraqDialog(
      title: 'تغيير مقعد ${widget.passenger.name}',
      onClose: isBusy ? null : () => Navigator.pop(context),
      maxWidth: 480,
      children: [
        Text(
          'المقعد الحالي: ${widget.passenger.seatNumber ?? '-'}'
          '${seat == null ? '' : ' • المقعد الجديد: $seat'}',
          style: BoraqText.labelLg.on(BoraqColors.onSurface),
        ),
        SeatPicker(
          tripId: widget.tripId,
          picked: {?seat},
          onPick: (number) => setState(() => _seat = number),
        ),
        BoraqFormActions(
          submitKey: const ValueKey('submit-seat'),
          submitLabel: 'حفظ المقعد',
          isBusy: isBusy,
          failure: failure,
          onSubmit: seat == null ? null : () => _submit(seat),
        ),
      ],
    );
  }
}
