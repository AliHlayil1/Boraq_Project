import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_select_menu.dart';

import '../../domain/entities/dashboard_snapshot.dart';

/// Trips per weekday, with the busiest day highlighted.
class WeeklyTripsChart extends StatelessWidget {
  const WeeklyTripsChart({
    super.key,
    required this.statistics,
    required this.period,
    required this.referenceDate,
    required this.onPeriodChanged,
  });

  final TripStatistics statistics;
  final StatisticsPeriod period;
  final DateTime referenceDate;
  final ValueChanged<StatisticsPeriod> onPeriodChanged;

  @override
  Widget build(BuildContext context) {
    final description = switch (period) {
      StatisticsPeriod.last7Days => 'الرحلات المنفذة في سبعة أيام آخرها اليوم',
      StatisticsPeriod.last30Days =>
        'توزيع رحلات آخر 30 يوماً حسب أيام الأسبوع',
      StatisticsPeriod.currentMonth =>
        'توزيع رحلات شهر ${BoraqFormat.month(referenceDate)} '
            'حسب أيام الأسبوع',
    };
    return BoraqCard(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: BoraqSpacing.lg,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: BoraqSpacing.sm,
            runSpacing: BoraqSpacing.sm,
            children: [
              BoraqSectionTitle(
                title: 'إحصائيات الرحلات',
                subtitle:
                    '$description '
                    '(إجمالي ${BoraqFormat.trips(statistics.total)})',
              ),
              _PeriodSelector(period: period, onChanged: onPeriodChanged),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Row(
                children: [
                  for (final day in statistics.days)
                    Expanded(
                      child: _DayBar(
                        day: day,
                        peakCount: statistics.peakCount,
                        isPeak: statistics.isPeak(day),
                      ),
                    ),
                ],
              ),
              const Divider(),
              const Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: BoraqSpacing.md,
                runSpacing: BoraqSpacing.xs,
                children: [
                  _LegendEntry(
                    color: BoraqColors.secondary,
                    label: 'رحلات مكتملة وجارية',
                  ),
                  _LegendEntry(
                    color: BoraqColors.accent,
                    label: 'ذروة التشغيل الأسبوعي',
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  const _PeriodSelector({required this.period, required this.onChanged});

  final StatisticsPeriod period;
  final ValueChanged<StatisticsPeriod> onChanged;

  static String _label(StatisticsPeriod period) => switch (period) {
    StatisticsPeriod.last7Days => 'آخر 7 أيام',
    StatisticsPeriod.last30Days => 'آخر 30 يوماً',
    StatisticsPeriod.currentMonth => 'هذا الشهر',
  };

  @override
  Widget build(BuildContext context) {
    return BoraqSelectMenu(
      options: StatisticsPeriod.values,
      selected: period,
      labelOf: _label,
      onChanged: onChanged,
    );
  }
}

class _DayBar extends StatelessWidget {
  const _DayBar({
    required this.day,
    required this.peakCount,
    required this.isPeak,
  });

  static const _trackHeight = 160.0;
  static const _topCorners = BorderRadius.vertical(top: Radius.circular(8));

  final DailyTripCount day;
  final int peakCount;
  final bool isPeak;

  @override
  Widget build(BuildContext context) {
    final weekday = BoraqFormat.weekday(day.weekday);
    final summary = '$weekday: ${BoraqFormat.trips(day.count)}';
    return Tooltip(
      message: summary,
      excludeFromSemantics: true,
      child: Semantics(
        label: summary,
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            spacing: BoraqSpacing.sm,
            children: [
              Text(
                BoraqFormat.number(day.count),
                style: BoraqText.labelMd.on(BoraqColors.onSurface),
              ),
              Container(
                constraints: const BoxConstraints(maxWidth: 38),
                height: _trackHeight,
                alignment: Alignment.bottomCenter,
                decoration: const BoxDecoration(
                  color: BoraqColors.surfaceContainerLow,
                  borderRadius: _topCorners,
                ),
                child: AnimatedContainer(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : BoraqMotion.stateChange,
                  curve: Curves.easeOut,
                  height: peakCount == 0
                      ? 0
                      : _trackHeight * day.count / peakCount,
                  decoration: BoxDecoration(
                    color: isPeak ? BoraqColors.accent : BoraqColors.secondary,
                    borderRadius: _topCorners,
                  ),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  weekday,
                  style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendEntry extends StatelessWidget {
  const _LegendEntry({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: BoraqSpacing.sm,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(6),
          ),
          child: const SizedBox.square(dimension: 12),
        ),
        Text(label, style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant)),
      ],
    );
  }
}
