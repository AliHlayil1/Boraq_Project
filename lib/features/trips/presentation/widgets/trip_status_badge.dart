import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/boraq_badge.dart';
import '../../domain/entities/trip.dart';

String tripStatusLabel(TripStatus status) => switch (status) {
  TripStatus.scheduled => 'مجدولة',
  TripStatus.ongoing => 'جارية',
  TripStatus.completed => 'مكتملة',
  TripStatus.cancelled => 'ملغاة',
};

class TripStatusBadge extends StatelessWidget {
  const TripStatusBadge({super.key, required this.status});

  final TripStatus status;

  @override
  Widget build(BuildContext context) {
    return BoraqBadge(
      label: tripStatusLabel(status),
      tone: switch (status) {
        TripStatus.scheduled => BoraqTone.info,
        TripStatus.ongoing => BoraqTone.accent,
        TripStatus.completed => BoraqTone.success,
        TripStatus.cancelled => BoraqTone.error,
      },
      showDot: true,
      verticalPadding: 4,
    );
  }
}
