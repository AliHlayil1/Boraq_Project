import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_list_card.dart';
import 'package:boraq_shared/core/widgets/boraq_row_action.dart';
import 'package:boraq_shared/core/widgets/boraq_table.dart';

import '../../domain/company.dart';
import 'company_labels.dart';
import 'platform_actions.dart';

/// A table of company admins, each of whom can be activated or deactivated.
class AdminsCard extends ConsumerWidget {
  const AdminsCard({
    super.key,
    required this.title,
    required this.platform,
    required this.admins,
    this.showsCompany = true,
    this.filters = const [],
    required this.empty,
  });

  final String title;
  final Platform platform;
  final List<CompanyAdmin> admins;
  final bool showsCompany;
  final List<Widget> filters;
  final BoraqEmptyState empty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final muted = BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant);
    return BoraqListCard(
      title: title,
      filters: filters,
      empty: empty,
      minWidth: showsCompany ? 820 : 640,
      columns: [
        const BoraqTableColumn('الاسم', flex: 22),
        const BoraqTableColumn('البريد الإلكتروني', flex: 28),
        const BoraqTableColumn('رقم الهاتف', flex: 18),
        if (showsCompany) const BoraqTableColumn('الشركة', flex: 24),
        const BoraqTableColumn('الحالة', flex: 14),
        const BoraqTableColumn('إجراءات', flex: 10),
      ],
      rows: [
        for (final admin in admins)
          BoraqTableRow(
            key: ValueKey(admin.id),
            cells: [
              BoraqCell(admin.name),
              BoraqCell(BoraqFormat.ltr(admin.email), style: muted),
              BoraqCell(switch (admin.phone) {
                null => 'غير مسجل',
                final phone => BoraqFormat.ltr(phone),
              }, style: muted),
              if (showsCompany) BoraqCell(admin.companyName, style: muted),
              AccountStatusBadge(isActive: admin.isActive),
              BoraqRowAction(
                key: ValueKey('toggle-${admin.id}'),
                icon: admin.isActive
                    ? Icons.block_outlined
                    : Icons.check_circle_outline,
                tooltip: admin.isActive
                    ? 'إيقاف حساب ${admin.name}'
                    : 'تفعيل حساب ${admin.name}',
                onPressed: () => PlatformActions(context, ref).toggleAdmin(
                  admin,
                  isLastActive: !platform
                      .adminsOf(admin.companyId)
                      .any((it) => it.isActive && it.id != admin.id),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
