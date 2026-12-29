import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../navigation/admin_destination.dart';

/// Whole days in Syria, from the start of [from] up to the start of [to].
typedef DateRange = ({DateTime from, DateTime to});

/// How far back a list or report goes. Every period includes today.
enum BoraqPeriod {
  today('اليوم', 1),
  last7Days('آخر 7 أيام', 7),
  last30Days('آخر 30 يوماً', 30),
  last90Days('آخر 90 يوماً', 90),
  lastYear('آخر سنة', 365);

  const BoraqPeriod(this.label, this.days);

  final String label;
  final int days;

  DateRange endingOn(DateTime day) => (
    from: DateTime(day.year, day.month, day.day - days + 1),
    to: DateTime(day.year, day.month, day.day + 1),
  );
}

/// The period chosen on a screen, kept while it is open.
final periodProvider = NotifierProvider.autoDispose
    .family<PeriodChoice, BoraqPeriod, AdminDestination>(PeriodChoice.new);

class PeriodChoice extends Notifier<BoraqPeriod> {
  PeriodChoice(this.destination);

  final AdminDestination destination;

  @override
  BoraqPeriod build() => BoraqPeriod.last30Days;

  void show(BoraqPeriod period) => state = period;
}
