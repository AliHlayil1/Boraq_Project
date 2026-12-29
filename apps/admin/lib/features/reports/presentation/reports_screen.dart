import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/navigation/admin_destination.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_admin_shell.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_card_grid.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_list_card.dart';
import 'package:boraq_shared/core/widgets/boraq_page_header.dart';
import 'package:boraq_shared/core/widgets/boraq_period_menu.dart';
import 'package:boraq_shared/core/widgets/boraq_summary_grid.dart';
import 'package:boraq_shared/core/widgets/boraq_table.dart';
import 'package:boraq_shared/features/trips/presentation/widgets/trip_status_badge.dart';

import '../domain/entities/company_report.dart';
import 'reports_providers.dart';

/// What trips earned and cost, in total, by route and one by one. Only the
/// company admin gets here.
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BoraqPage(
      child: BoraqAsyncView(
        value: ref.watch(reportProvider),
        onRetry: () => ref.invalidate(reportProvider),
        builder: (report) => _content(ref, report),
      ),
    );
  }

  Widget _content(WidgetRef ref, CompanyReport report) {
    final total = report.total;
    const noTrips = BoraqEmptyState(
      icon: Icons.bar_chart_outlined,
      title: 'لا توجد رحلات في هذه الفترة',
      message: 'اختر فترة أطول لعرض النتائج.',
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.lg,
      children: [
        BoraqPageHeader(
          title: 'التقارير',
          subtitle: 'نتائج الرحلات التي انطلقت أو تنطلق في الفترة المختارة.',
          isDemo: report.isDemo,
          actions: const [
            BoraqPeriodMenu(destination: AdminDestination.reports),
          ],
        ),
        BoraqCardGrid(
          columnsFor: (width) => switch (width) {
            >= 860 => 3,
            >= 560 => 2,
            _ => 1,
          },
          children: [
            BoraqSummaryCard(
              title: 'الرحلات',
              value: BoraqFormat.number(total.trips),
              icon: Icons.route_outlined,
              iconBackground: BoraqColors.primaryContainer,
              iconColor: BoraqColors.primary,
            ),
            BoraqSummaryCard(
              title: 'الحجوزات',
              value: BoraqFormat.number(total.bookings),
              icon: Icons.confirmation_number_outlined,
              iconBackground: BoraqColors.secondaryContainer,
              iconColor: BoraqColors.onSecondaryContainer,
            ),
            BoraqSummaryCard(
              title: 'المسافرون (نسبة الإشغال ${total.occupancyPercent}%)',
              value: BoraqFormat.number(total.passengers),
              icon: Icons.groups_outlined,
              iconBackground: BoraqColors.accentContainer,
              iconColor: BoraqColors.onAccentContainer,
            ),
            BoraqSummaryCard(
              title: 'الإيرادات',
              value: BoraqFormat.syp(total.revenueSyp),
              icon: Icons.payments_outlined,
              iconBackground: BoraqColors.successContainer,
              iconColor: BoraqColors.onSuccessContainer,
            ),
            BoraqSummaryCard(
              title: 'المصاريف',
              value: BoraqFormat.syp(total.expensesSyp),
              icon: Icons.receipt_long_outlined,
              iconBackground: BoraqColors.warningContainer,
              iconColor: BoraqColors.onWarningContainer,
            ),
            BoraqSummaryCard(
              title: 'الصافي',
              value: _signedSyp(total.netSyp),
              icon: Icons.account_balance_wallet_outlined,
              iconBackground: BoraqColors.primaryContainer,
              iconColor: BoraqColors.primary,
            ),
          ],
        ),
        Text(
          'الإيرادات: المبالغ المدفوعة دون المُستردة. الصافي: الإيرادات ناقص '
          'المصاريف. الإشغال: المقاعد المحجوزة من كل المقاعد. لا تُحسب الرحلات '
          'الملغاة في العدد والإشغال، وتُحسب مصاريفها.',
          style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
        ),
        BoraqListCard(
          title: 'أداء المسارات',
          subtitle: 'من الأعلى إيراداً إلى الأدنى',
          empty: noTrips,
          minWidth: 760,
          columns: const [
            BoraqTableColumn('المسار', flex: 22),
            BoraqTableColumn('الرحلات', flex: 10),
            BoraqTableColumn('الإشغال', flex: 10),
            BoraqTableColumn('الإيرادات', flex: 18),
            BoraqTableColumn('المصاريف', flex: 18),
            BoraqTableColumn('الصافي', flex: 18),
          ],
          rows: [
            for (final (:route, :figures) in report.routes)
              BoraqTableRow(
                key: ValueKey(route),
                cells: [
                  BoraqCell(route),
                  BoraqCell(BoraqFormat.number(figures.trips), style: _body),
                  BoraqCell('${figures.occupancyPercent}%', style: _body),
                  ..._money(figures),
                ],
              ),
          ],
        ),
        BoraqListCard(
          title: 'تفاصيل الرحلات',
          subtitle: 'تفاصيل الحجوزات والدفعات والمصاريف في شاشاتها',
          empty: report.trips.isEmpty
              ? noTrips
              : const BoraqEmptyState(
                  icon: Icons.search_off,
                  title: 'لا توجد رحلات مطابقة للبحث',
                  message: 'غيّر كلمات البحث لعرض النتائج.',
                ),
          minWidth: 940,
          columns: const [
            BoraqTableColumn('الرحلة', flex: 20),
            BoraqTableColumn('الانطلاق', flex: 13),
            BoraqTableColumn('الحالة', flex: 13),
            BoraqTableColumn('المسافرون', flex: 12),
            BoraqTableColumn('الإيرادات', flex: 16),
            BoraqTableColumn('المصاريف', flex: 16),
            BoraqTableColumn('الصافي', flex: 16),
          ],
          rows: [
            for (final TripReport(:trip, :figures) in ref.watch(
              visibleTripReportsProvider,
            ))
              BoraqTableRow(
                key: ValueKey(trip.id),
                cells: [
                  BoraqCell(
                    trip.route,
                    detail: BoraqFormat.ltr(trip.reference),
                  ),
                  BoraqCell(
                    BoraqFormat.date(trip.departureAt),
                    detail: BoraqFormat.time(trip.departureAt),
                    style: _body,
                  ),
                  TripStatusBadge(status: trip.status),
                  BoraqCell(
                    figures.seats == 0
                        ? '-'
                        : '${figures.passengers} من ${figures.seats}',
                    style: _body,
                  ),
                  ..._money(figures),
                ],
              ),
          ],
        ),
      ],
    );
  }

  static final _body = BoraqText.bodyMd.on(BoraqColors.onSurface);

  static List<Widget> _money(TripFigures figures) => [
    BoraqCell(BoraqFormat.syp(figures.revenueSyp), style: _body),
    BoraqCell(BoraqFormat.syp(figures.expensesSyp), style: _body),
    BoraqCell(
      _signedSyp(figures.netSyp),
      style: BoraqText.labelLg.on(
        figures.netSyp < 0 ? BoraqColors.error : BoraqColors.onSurface,
      ),
    ),
  ];

  /// Keeps the minus sign in front of the amount.
  static String _signedSyp(int amount) => amount < 0
      ? '${BoraqFormat.ltr('-${BoraqFormat.number(-amount)}')} ل.س'
      : BoraqFormat.syp(amount);
}
