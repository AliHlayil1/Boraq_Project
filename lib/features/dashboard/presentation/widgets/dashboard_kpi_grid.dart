import 'package:material_ui/material_ui.dart';

import '../../../../core/formatting/boraq_formatters.dart';
import '../../../../core/theme/boraq_theme.dart';
import '../../../../core/widgets/boraq_badge.dart';
import '../../../../core/widgets/boraq_card.dart';
import '../../../../core/widgets/boraq_card_grid.dart';
import '../../../../core/widgets/boraq_icon_tile.dart';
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
          note: _ChangeBadge(change: summary.tripsChange, suffix: ' عن الأمس'),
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
          title: 'إجمالي الحجوزات',
          icon: Icons.confirmation_number_outlined,
          iconBackground: BoraqColors.secondaryContainer,
          iconColor: BoraqColors.onSecondaryContainer,
          value: BoraqFormat.number(summary.bookings),
          note: _ChangeBadge(
            change: summary.bookingsChange,
            suffix: ' عن الأمس',
          ),
        ),
        _KpiCard(
          title: 'إجمالي المسافرين',
          icon: Icons.groups_outlined,
          iconBackground: BoraqColors.primaryContainer,
          iconColor: BoraqColors.primary,
          value: BoraqFormat.number(summary.passengers),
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
          value: BoraqFormat.syp(summary.revenueSyp),
          valueStyle: BoraqText.headlineLg,
          detail: 'المصاريف: ${BoraqFormat.syp(summary.expensesSyp)}',
          note: _ChangeBadge(change: summary.revenueChange),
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

class _ChangeBadge extends StatelessWidget {
  const _ChangeBadge({required this.change, this.suffix = ''});

  final double change;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    final (tone, icon) = switch (change) {
      > 0 => (BoraqTone.success, Icons.trending_up),
      < 0 => (BoraqTone.error, Icons.trending_down),
      _ => (BoraqTone.info, Icons.trending_flat),
    };
    return BoraqBadge(
      label: '${BoraqFormat.signedPercent(change)}$suffix',
      tone: tone,
      icon: icon,
    );
  }
}
