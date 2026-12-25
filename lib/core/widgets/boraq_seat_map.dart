import 'package:material_ui/material_ui.dart';

import '../seating/seat_layout.dart';
import '../theme/boraq_theme.dart';

/// A bus seen from above with its front at the top. Left is always the left of
/// a passenger facing forward, also in Arabic.
class BoraqSeatMap extends StatelessWidget {
  const BoraqSeatMap({super.key, required this.layout, this.onTap});

  final SeatLayout layout;

  /// Called for any place, with or without a seat. Null shows the map only.
  final void Function(int row, int column)? onTap;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: BoraqColors.surfaceContainerLow,
          border: Border.all(color: BoraqColors.outlineVariant),
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(28),
            bottom: Radius.circular(12),
          ),
        ),
        child: Column(
          spacing: 6,
          children: [
            Text(
              'مقدمة الحافلة',
              style: BoraqText.labelMd.on(BoraqColors.onSurfaceVariant),
            ),
            for (var row = 1; row <= layout.rows; row++)
              Row(
                textDirection: TextDirection.ltr,
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  for (var column = 1; column <= layout.columns; column++)
                    _Place(
                      key: ValueKey('place-$row-$column'),
                      seat: layout.seatAt(row, column),
                      onTap: onTap == null ? null : () => onTap!(row, column),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _Place extends StatelessWidget {
  const _Place({super.key, required this.seat, required this.onTap});

  final Seat? seat;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final seat = this.seat;
    if (seat == null && onTap == null) {
      return const SizedBox.square(dimension: 40);
    }
    return Semantics(
      label: seat == null ? 'مكان فارغ' : 'مقعد ${seat.number}',
      button: onTap != null,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: seat == null
            ? Colors.transparent
            : BoraqColors.secondaryContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BoraqRadius.control,
          side: BorderSide(
            color: seat == null
                ? BoraqColors.outlineVariant
                : BoraqColors.secondary,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox.square(
            dimension: 40,
            child: seat == null
                ? null
                : Padding(
                    padding: const EdgeInsets.all(2),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        seat.number,
                        style: BoraqText.labelLg.on(
                          BoraqColors.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
