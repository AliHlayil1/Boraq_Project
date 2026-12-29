import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_admin_shell.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_card_grid.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_list_card.dart';
import 'package:boraq_shared/core/widgets/boraq_page_header.dart';
import 'package:boraq_shared/core/widgets/boraq_row_action.dart';
import 'package:boraq_shared/core/widgets/boraq_summary_grid.dart';
import 'package:boraq_shared/core/widgets/boraq_table.dart';

import '../domain/company.dart';
import 'platform_providers.dart';
import 'super_admin_router.dart';
import 'widgets/company_labels.dart';
import 'widgets/platform_actions.dart';

/// Totals of the platform, then the same figures for each company.
class PlatformDashboardScreen extends ConsumerWidget {
  const PlatformDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BoraqPage(
      child: BoraqAsyncView(
        value: ref.watch(platformProvider),
        onRetry: () => ref.invalidate(platformProvider),
        builder: (platform) => _content(context, ref, platform),
      ),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, Platform platform) {
    String total(int Function(Company company) of) =>
        BoraqFormat.number(platform.total(of));
    final stopping = platform.count(CompanyStatus.stopping);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.lg,
      children: [
        BoraqPageHeader(
          title: 'نشاط المنصة',
          subtitle: 'أعداد فقط، دون بيانات المسافرين أو الموظفين أو المبالغ.',
          isDemo: platform.isDemo,
          actions: [
            OutlinedButton.icon(
              key: const ValueKey('refresh'),
              onPressed: () => ref.invalidate(platformProvider),
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('تحديث'),
            ),
            FilledButton.icon(
              key: const ValueKey('add-company'),
              onPressed: PlatformActions(context, ref).addCompany,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('إضافة شركة'),
            ),
          ],
        ),
        BoraqCardGrid(
          columnsFor: (width) => switch (width) {
            >= 840 => 3,
            >= 520 => 2,
            _ => 1,
          },
          children: [
            BoraqSummaryCard(
              title: 'الشركات المسجلة',
              value: BoraqFormat.number(platform.companies.length),
              detail: [
                'النشطة ${platform.count(CompanyStatus.active)}',
                if (stopping > 0) 'حجوزاتها متوقفة $stopping',
                'المتوقفة ${platform.count(CompanyStatus.inactive)}',
              ].join(' • '),
              icon: Icons.apartment_outlined,
              iconBackground: BoraqColors.primaryContainer,
              iconColor: BoraqColors.primary,
            ),
            BoraqSummaryCard(
              title: 'فرق الشركات',
              value: total((it) => it.staff),
              detail:
                  'الموظفون ${total((it) => it.employees)} • '
                  'المساعدون ${total((it) => it.assistants)}',
              icon: Icons.group_outlined,
              iconBackground: BoraqColors.secondaryContainer,
              iconColor: BoraqColors.onSecondaryContainer,
            ),
            BoraqSummaryCard(
              title: 'السائقون',
              value: total((it) => it.drivers),
              detail: 'سجلات لدى الشركات، دون حسابات',
              icon: Icons.badge_outlined,
              iconBackground: BoraqColors.secondaryContainer,
              iconColor: BoraqColors.onSecondaryContainer,
            ),
            BoraqSummaryCard(
              title: 'الحافلات المسجلة',
              value: total((it) => it.buses),
              detail: 'لدى كل الشركات',
              icon: Icons.directions_bus_outlined,
              iconBackground: BoraqColors.accentContainer,
              iconColor: BoraqColors.onAccentContainer,
            ),
            BoraqSummaryCard(
              title: 'رحلات اليوم',
              value: total((it) => it.tripsToday),
              detail: 'الجارية الآن ${total((it) => it.ongoingTrips)}',
              icon: Icons.route_outlined,
              iconBackground: BoraqColors.successContainer,
              iconColor: BoraqColors.onSuccessContainer,
            ),
            BoraqSummaryCard(
              title: 'حجوزات هذا الشهر',
              value: total((it) => it.bookingsThisMonth),
              detail: 'دون المرفوضة والملغاة',
              icon: Icons.confirmation_number_outlined,
              iconBackground: BoraqColors.warningContainer,
              iconColor: BoraqColors.onWarningContainer,
            ),
          ],
        ),
        BoraqListCard(
          title: 'ملخص التشغيل حسب الشركة',
          filters: [
            OutlinedButton(
              onPressed: () => context.go(PlatformDestination.companies.path),
              child: const Text('إدارة الشركات'),
            ),
          ],
          empty: const BoraqEmptyState(
            icon: Icons.apartment_outlined,
            title: 'لا توجد شركات بعد',
            message: 'أضف أول شركة مع حساب مديرها لتبدأ العمل.',
          ),
          minWidth: 860,
          columns: const [
            BoraqTableColumn('الشركة', flex: 28),
            BoraqTableColumn('الفريق', flex: 10),
            BoraqTableColumn('السائقون', flex: 11),
            BoraqTableColumn('الحافلات', flex: 11),
            BoraqTableColumn('رحلات اليوم', flex: 13),
            BoraqTableColumn('حجوزات الشهر', flex: 14),
            BoraqTableColumn('الحالة', flex: 19),
            BoraqTableColumn('التفاصيل', flex: 11),
          ],
          rows: [
            for (final company in platform.companies)
              BoraqTableRow(
                key: ValueKey(company.id),
                cells: [
                  BoraqCell(
                    company.name,
                    detail: company.city ?? 'المدينة غير مسجلة',
                  ),
                  for (final count in [
                    company.staff,
                    company.drivers,
                    company.buses,
                    company.tripsToday,
                    company.bookingsThisMonth,
                  ])
                    BoraqCell(
                      BoraqFormat.number(count),
                      style: BoraqText.bodyMd.on(BoraqColors.onSurface),
                    ),
                  CompanyStatusBadge(company.status),
                  BoraqRowAction(
                    key: ValueKey('open-${company.id}'),
                    icon: Icons.visibility_outlined,
                    tooltip: 'تفاصيل ${company.name}',
                    onPressed: () => context.go(companyPath(company.id)),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
