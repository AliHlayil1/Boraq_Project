import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../navigation/admin_destination.dart';
import '../time/boraq_period.dart';
import 'boraq_select_menu.dart';

/// Chooses the period of the screen at [destination].
class BoraqPeriodMenu extends ConsumerWidget {
  const BoraqPeriodMenu({super.key, required this.destination});

  final AdminDestination destination;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = periodProvider(destination);
    return BoraqSelectMenu(
      options: BoraqPeriod.values,
      selected: ref.watch(period),
      labelOf: (period) => period.label,
      onChanged: ref.read(period.notifier).show,
    );
  }
}
