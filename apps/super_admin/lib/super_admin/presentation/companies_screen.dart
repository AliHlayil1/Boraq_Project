import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_admin_shell.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_filter_tabs.dart';
import 'package:boraq_shared/core/widgets/boraq_list_card.dart';
import 'package:boraq_shared/core/widgets/boraq_page_header.dart';
import 'package:boraq_shared/core/widgets/boraq_row_action.dart';
import 'package:boraq_shared/core/widgets/boraq_search_field.dart';
import 'package:boraq_shared/core/widgets/boraq_table.dart';

import '../domain/company.dart';
import 'platform_providers.dart';
import 'super_admin_router.dart';
import 'widgets/company_labels.dart';
import 'widgets/platform_actions.dart';

class CompaniesScreen extends ConsumerWidget {
  const CompaniesScreen({super.key});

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
    final filter = ref.read(companyFilterProvider.notifier);
    final actions = PlatformActions(context, ref);
    final muted = BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.lg,
      children: [
        BoraqPageHeader(
          title: 'شركات النقل',
          subtitle: 'لكل شركة بياناتها ومديرها، ولا ترى شركة بيانات غيرها.',
          isDemo: platform.isDemo,
          actions: [
            FilledButton.icon(
              key: const ValueKey('add-company'),
              onPressed: actions.addCompany,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('إضافة شركة'),
            ),
          ],
        ),
        BoraqListCard(
          title: 'سجل الشركات',
          filters: [
            SizedBox(
              width: 280,
              child: BoraqSearchField(
                key: const ValueKey('company-search'),
                hintText: 'ابحث باسم الشركة أو المدينة...',
                onChanged: filter.search,
              ),
            ),
            BoraqFilterTabs(
              keyPrefix: 'company-filter',
              values: CompanyStatus.values,
              labelOf: companyStatusLabel,
              selected: ref.watch(companyFilterProvider).status,
              onChanged: filter.show,
            ),
          ],
          empty: platform.companies.isEmpty
              ? const BoraqEmptyState(
                  icon: Icons.apartment_outlined,
                  title: 'لا توجد شركات بعد',
                  message: 'أضف أول شركة مع حساب مديرها لتبدأ العمل.',
                )
              : const BoraqEmptyState(
                  icon: Icons.apartment_outlined,
                  title: 'لا توجد شركات مطابقة',
                  message: 'غيّر الحالة أو كلمات البحث لعرض النتائج.',
                ),
          minWidth: 860,
          columns: const [
            BoraqTableColumn('الشركة', flex: 28),
            BoraqTableColumn('رقم الهاتف', flex: 20),
            BoraqTableColumn('المدير', flex: 22),
            BoraqTableColumn('الحالة', flex: 18),
            BoraqTableColumn('إجراءات', flex: 16),
          ],
          rows: [
            for (final company in ref.watch(visibleCompaniesProvider))
              BoraqTableRow(
                key: ValueKey(company.id),
                cells: [
                  BoraqCell(
                    company.name,
                    detail: company.city ?? 'المدينة غير مسجلة',
                  ),
                  BoraqCell(switch (company.phone) {
                    null => 'غير مسجل',
                    final phone => BoraqFormat.ltr(phone),
                  }, style: muted),
                  BoraqCell(_activeAdmins(platform, company), style: muted),
                  CompanyStatusBadge(company.status),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BoraqRowAction(
                        key: ValueKey('open-${company.id}'),
                        icon: Icons.visibility_outlined,
                        tooltip: 'تفاصيل ${company.name}',
                        onPressed: () => context.go(companyPath(company.id)),
                      ),
                      BoraqRowAction(
                        key: ValueKey('edit-${company.id}'),
                        icon: Icons.edit_outlined,
                        tooltip: 'تعديل ${company.name}',
                        onPressed: () => actions.editCompany(company),
                      ),
                      if (company.status == CompanyStatus.inactive)
                        BoraqRowAction(
                          key: ValueKey('activate-${company.id}'),
                          icon: Icons.check_circle_outline,
                          tooltip: 'تفعيل ${company.name}',
                          onPressed: () => actions.activateCompany(company),
                        )
                      else
                        BoraqRowAction(
                          key: ValueKey('deactivate-${company.id}'),
                          icon: Icons.block_outlined,
                          tooltip: 'إيقاف ${company.name}',
                          onPressed: () => actions.deactivateCompany(company),
                        ),
                    ],
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }

  static String _activeAdmins(Platform platform, Company company) {
    final names = [
      for (final admin in platform.adminsOf(company.id))
        if (admin.isActive) admin.name,
    ];
    return names.isEmpty ? 'لا يوجد مدير نشط' : names.join('، ');
  }
}
