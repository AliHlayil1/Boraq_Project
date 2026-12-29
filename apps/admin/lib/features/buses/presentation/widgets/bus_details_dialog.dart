import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_dialog.dart';
import 'package:boraq_shared/core/widgets/boraq_seat_map.dart';

import '../../domain/entities/bus.dart';
import 'bus_status_badge.dart';

class BusDetailsDialog extends StatelessWidget {
  const BusDetailsDialog({super.key, required this.bus});

  final Bus bus;

  @override
  Widget build(BuildContext context) {
    return BoraqDialog(
      title: 'الحافلة ${bus.plate}',
      badge: BusStatusBadge(status: bus.status),
      onClose: () => Navigator.pop(context),
      maxWidth: 480,
      children: [
        Text(
          '${bus.name} • ${BoraqFormat.seats(bus.layout.seats.length)}',
          style: BoraqText.labelLg.on(BoraqColors.onSurface),
        ),
        BoraqSeatMap(layout: bus.layout),
      ],
    );
  }
}
