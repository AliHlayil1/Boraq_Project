import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_admin_shell.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_filter_tabs.dart';
import 'package:boraq_shared/core/widgets/boraq_page_header.dart';
import 'package:boraq_shared/core/widgets/boraq_search_field.dart';

import '../domain/company.dart';
import 'platform_providers.dart';
import 'widgets/admins_card.dart';
import 'widgets/platform_actions.dart';

/// The admin accounts of every company. Each company manages its other staff.
class AdminsScreen extends ConsumerWidget {
  const AdminsScreen({super.key});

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
    final filter = ref.read(adminFilterProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.lg,
      children: [
        BoraqPageHeader(
          title: 'مدراء الشركات',
          subtitle: 'ينشئ كل مدير حسابات موظفي شركته ومساعديها بنفسه.',
          isDemo: platform.isDemo,
          actions: [
            FilledButton.icon(
              key: const ValueKey('add-admin'),
              // An account needs a company.
              onPressed: platform.companies.isEmpty
                  ? null
                  : () => PlatformActions(
                      context,
                      ref,
                    ).addAdmin(platform.companies),
              icon: const Icon(Icons.person_add_alt_outlined, size: 18),
              label: const Text('إضافة مدير'),
            ),
          ],
        ),
        AdminsCard(
          title: 'سجل المدراء',
          platform: platform,
          admins: ref.watch(visibleAdminsProvider),
          filters: [
            SizedBox(
              width: 280,
              child: BoraqSearchField(
                key: const ValueKey('admin-search'),
                hintText: 'ابحث بالاسم أو البريد أو الشركة...',
                onChanged: filter.search,
              ),
            ),
            BoraqFilterTabs(
              keyPrefix: 'admin-filter',
              values: AccountStatus.values,
              labelOf: (status) => switch (status) {
                AccountStatus.active => 'نشط',
                AccountStatus.inactive => 'متوقف',
              },
              selected: ref.watch(adminFilterProvider).status,
              onChanged: filter.show,
            ),
          ],
          empty: platform.admins.isEmpty
              ? const BoraqEmptyState(
                  icon: Icons.group_outlined,
                  title: 'لا يوجد مدراء بعد',
                  message: 'يُنشأ حساب المدير الأول عند إضافة شركته.',
                )
              : const BoraqEmptyState(
                  icon: Icons.group_outlined,
                  title: 'لا توجد حسابات مطابقة',
                  message: 'غيّر الحالة أو كلمات البحث لعرض النتائج.',
                ),
        ),
      ],
    );
  }
}
