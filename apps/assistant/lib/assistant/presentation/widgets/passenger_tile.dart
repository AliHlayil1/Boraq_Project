import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_badge.dart';

import '../../domain/assigned_trip.dart';

/// A passenger with their seat, and whether they are on the bus.
class PassengerTile extends StatelessWidget {
  const PassengerTile({super.key, required this.passenger, this.action});

  final TripPassenger passenger;

  /// Shown instead of the status, for a passenger still to board.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: BoraqColors.surface,
        borderRadius: BoraqRadius.control,
        border: Border.all(color: BoraqColors.outlineVariant),
      ),
      child: Row(
        spacing: 12,
        children: [
          Semantics(
            label: 'المقعد ${passenger.seat}',
            excludeSemantics: true,
            child: Container(
              constraints: const BoxConstraints(minWidth: 40),
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: BoraqColors.primaryContainer,
                borderRadius: BoraqRadius.control,
              ),
              child: Text(
                passenger.seat,
                textDirection: TextDirection.ltr,
                style: BoraqText.labelLg.on(BoraqColors.primary),
              ),
            ),
          ),
          Expanded(
            child: Text(
              passenger.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: BoraqText.labelLg.on(BoraqColors.onSurface),
            ),
          ),
          if (passenger.isBoarded)
            const BoraqBadge(
              label: 'صعد',
              tone: BoraqTone.success,
              icon: Icons.check,
            )
          else
            action ??
                const BoraqBadge(label: 'لم يصعد', tone: BoraqTone.warning),
        ],
      ),
    );
  }
}
