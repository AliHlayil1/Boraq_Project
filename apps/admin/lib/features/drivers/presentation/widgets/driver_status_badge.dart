import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/widgets/boraq_badge.dart';

import '../../domain/entities/driver.dart';

String driverStatusLabel(DriverStatus status) => switch (status) {
  DriverStatus.available => 'متاح',
  DriverStatus.onTrip => 'في رحلة',
  DriverStatus.inactive => 'متوقف',
};

class DriverStatusBadge extends StatelessWidget {
  const DriverStatusBadge({super.key, required this.status});

  final DriverStatus status;

  @override
  Widget build(BuildContext context) {
    return BoraqBadge(
      label: driverStatusLabel(status),
      tone: switch (status) {
        DriverStatus.available => BoraqTone.success,
        DriverStatus.onTrip => BoraqTone.accent,
        DriverStatus.inactive => BoraqTone.error,
      },
      showDot: true,
      verticalPadding: 4,
    );
  }
}
