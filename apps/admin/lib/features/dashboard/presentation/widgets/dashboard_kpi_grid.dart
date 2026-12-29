import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_badge.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_card_grid.dart';
import 'package:boraq_shared/core/widgets/boraq_icon_tile.dart';

import '../../domain/entities/dashboard_snapshot.dart';

class DashboardKpiGrid extends StatelessWidget {
  const DashboardKpiGrid({super.key, required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    return BoraqCardGrid(
      columnsFor: (width) => switch (width) {
        >= 860 => 3,
        >= 560 => 2,
        _ => 1,
      },
      children: [
        _KpiCard(
          title: 'إجمالي الرحلات اليوم',
          icon: Icons.route_outlined,
          iconBackground: BoraqColors.primaryContainer,
          iconColor: BoraqColors.primary,
          value: BoraqFormat.number(summary.tripsToday),
          note: _Comparison(
            today: summary.tripsToday,
            yesterday: summary.tripsYesterday,
          ),
        ),
        _KpiCard(
          title: 'الرحلات النشطة',
          icon: Icons.departure_board_outlined,
          iconBackground: BoraqColors.accentContainer,
          iconColor: BoraqColors.onAccentContainer,
          value: BoraqFormat.number(summary.activeTrips),
          note: const BoraqBadge(
            label: 'على الطرق الآن',
            tone: BoraqTone.accent,
            showDot: true,
          ),
        ),
        _KpiCard(
          title: 'حجوزات اليوم',
          icon: Icons.confirmation_number_outlined,
          iconBackground: BoraqColors.secondaryContainer,
          iconColor: BoraqColors.onSecondaryContainer,
          value: BoraqFormat.number(summary.bookingsToday),
          note: _Comparison(
            today: summary.bookingsToday,
            yesterday: summary.bookingsYesterday,
          ),
        ),
        _KpiCard(
          title: 'مسافرو رحلات اليوم',
          icon: Icons.groups_outlined,
          iconBackground: BoraqColors.primaryContainer,
          iconColor: BoraqColors.primary,
          value: BoraqFormat.number(summary.passengersToday),
          note: BoraqBadge(
            label: 'نسبة الإشغال ${summary.occupancyPercent}%',
            tone: BoraqTone.info,
          ),
        ),
        _KpiCard(
          title: 'الإيرادات اليوم',
          icon: Icons.payments_outlined,
          iconBackground: BoraqColors.successContainer,
          iconColor: BoraqColors.onSuccessContainer,
          value: BoraqFormat.syp(summary.revenueTodaySyp),
          valueStyle: BoraqText.headlineLg,
          detail: 'المصاريف: ${BoraqFormat.syp(summary.expensesTodaySyp)}',
          note: _Comparison(
            today: summary.revenueTodaySyp,
            yesterday: summary.revenueYesterdaySyp,
          ),
        ),
        _KpiCard(
          title: 'الحافلات المتاحة',
          icon: Icons.directions_bus_outlined,
          iconBackground: BoraqColors.surfaceContainer,
          iconColor: BoraqColors.primary,
          value: BoraqFormat.number(summary.availableBuses),
          note: Text(
            'من أصل ${summary.totalBuses} حافلة',
            style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.value,
    required this.note,
    this.valueStyle = BoraqText.displayMd,
    this.detail,
  });

  final String title;
  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String value;
  final TextStyle valueStyle;
  final String? detail;
  final Widget note;

  @override
  Widget build(BuildContext context) {
    final detail = this.detail;
    return BoraqCard(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: BoraqText.titleMd.on(BoraqColors.onSurfaceVariant),
                ),
              ),
              BoraqIconTile(
                icon: icon,
                background: iconBackground,
                foreground: iconColor,
              ),
            ],
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: BoraqSpacing.sm,
            runSpacing: BoraqSpacing.xs,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(value, style: valueStyle.on(BoraqColors.onSurface)),
                  if (detail != null)
                    Text(
                      detail,
                      style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
                    ),
                ],
              ),
              note,
            ],
          ),
        ],
      ),
    );
  }
}

/// How today compares to yesterday. There is no percentage of nothing.
class _Comparison extends StatelessWidget {
  const _Comparison({required this.today, required this.yesterday});

  final int today;
  final int yesterday;

  @override
  Widget build(BuildContext context) {
    if (yesterday == 0) {
      return Text(
        'لا شيء أمس للمقارنة',
        style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
      );
    }
    final change = ((today - yesterday) * 1000 / yesterday).round() / 10;
    final (tone, icon) = switch (change) {
      > 0 => (BoraqTone.success, Icons.trending_up),
      < 0 => (BoraqTone.error, Icons.trending_down),
      _ => (BoraqTone.info, Icons.trending_flat),
    };
    return BoraqBadge(
      label: '${BoraqFormat.signedPercent(change)} عن الأمس',
      tone: tone,
      icon: icon,
    );
  }
}
