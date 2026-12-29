import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/widgets/boraq_badge.dart';

import '../../domain/entities/bus.dart';

String busStatusLabel(BusStatus status) => switch (status) {
  BusStatus.available => 'متاحة',
  BusStatus.onTrip => 'في رحلة',
  BusStatus.inactive => 'متوقفة',
};

class BusStatusBadge extends StatelessWidget {
  const BusStatusBadge({super.key, required this.status});

  final BusStatus status;

  @override
  Widget build(BuildContext context) {
    return BoraqBadge(
      label: busStatusLabel(status),
      tone: switch (status) {
        BusStatus.available => BoraqTone.success,
        BusStatus.onTrip => BoraqTone.accent,
        BusStatus.inactive => BoraqTone.error,
      },
      showDot: true,
      verticalPadding: 4,
    );
  }
}
