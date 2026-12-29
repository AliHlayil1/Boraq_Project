import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_admin_shell.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_badge.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_filter_tabs.dart';
import 'package:boraq_shared/core/widgets/boraq_list_card.dart';
import 'package:boraq_shared/core/widgets/boraq_notice.dart';
import 'package:boraq_shared/core/widgets/boraq_page_header.dart';
import 'package:boraq_shared/core/widgets/boraq_row_action.dart';
import 'package:boraq_shared/core/widgets/boraq_summary_grid.dart';
import 'package:boraq_shared/core/widgets/boraq_table.dart';

import '../domain/entities/staff_member.dart';
import 'staff_providers.dart';
import 'widgets/staff_form_dialog.dart';

/// Employee and assistant accounts. Only the company admin gets here.
class EmployeesScreen extends ConsumerWidget {
  const EmployeesScreen({super.key});

  /// Creates an account, or edits [member] when given.
  Future<void> _showForm(
    BuildContext context,
    WidgetRef ref, [
    StaffMember? member,
  ]) async {
    final staff = ref.read(staffProvider.notifier);
    final isSaved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => member == null
          ? StaffFormDialog.create(onCreate: staff.create)
          : StaffFormDialog.edit(
              member: member,
              onSave: (details) => staff.save(member, details),
            ),
    );
    if (isSaved != true || !context.mounted) return;
    showBoraqNotice(
      context,
      member == null ? 'تم إنشاء الحساب' : 'تم حفظ تعديلات الحساب',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BoraqPage(
      child: BoraqAsyncView(
        value: ref.watch(staffProvider),
        onRetry: () => ref.invalidate(staffProvider),
        builder: (overview) => _content(context, ref, overview),
      ),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, StaffOverview overview) {
    final inactive = overview.members.where((it) => !it.isActive).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.lg,
      children: [
        BoraqPageHeader(
          title: 'الموظفون والمعاونون',
          subtitle: 'حسابات فريق الشركة. لكل الموظفين الصلاحيات نفسها.',
          isDemo: overview.isDemo,
          actions: [
            FilledButton.icon(
              key: const ValueKey('add-staff'),
              onPressed: () => _showForm(context, ref),
              icon: const Icon(Icons.person_add_alt_outlined, size: 18),
              label: const Text('إنشاء حساب جديد'),
            ),
          ],
        ),
        BoraqSummaryGrid(
          cards: [
            for (final (title, count, icon, background, foreground) in [
              (
                'إجمالي الحسابات',
                overview.members.length,
                Icons.manage_accounts_outlined,
                BoraqColors.primaryContainer,
                BoraqColors.primary,
              ),
              (
                'الموظفون',
                overview.count(StaffRole.employee),
                Icons.badge_outlined,
                BoraqColors.secondaryContainer,
                BoraqColors.onSecondaryContainer,
              ),
              (
                'المعاونون',
                overview.count(StaffRole.assistant),
                Icons.support_agent_outlined,
                BoraqColors.accentContainer,
                BoraqColors.onAccentContainer,
              ),
              (
                'حسابات متوقفة',
                inactive,
                Icons.block_outlined,
                BoraqColors.errorContainer,
                BoraqColors.onErrorContainer,
              ),
            ])
              BoraqSummaryCard(
                title: title,
                value: BoraqFormat.number(count),
                icon: icon,
                iconBackground: background,
                iconColor: foreground,
              ),
          ],
        ),
        BoraqListCard(
          title: 'سجل الحسابات',
          filters: [
            BoraqFilterTabs(
              keyPrefix: 'staff-filter',
              values: StaffRole.values,
              labelOf: staffRoleLabel,
              selected: ref.watch(staffRoleFilterProvider),
              onChanged: ref.read(staffRoleFilterProvider.notifier).show,
            ),
          ],
          empty: overview.members.isEmpty
              ? const BoraqEmptyState(
                  icon: Icons.manage_accounts_outlined,
                  title: 'لا توجد حسابات بعد',
                  message: 'تظهر هنا حسابات الموظفين والمعاونين بعد إنشائها.',
                )
              : const BoraqEmptyState(
                  icon: Icons.manage_accounts_outlined,
                  title: 'لا توجد حسابات مطابقة للتصفية الحالية',
                  message: 'غيّر الدور أو كلمات البحث لعرض النتائج.',
                ),
          minWidth: 640,
          columns: const [
            BoraqTableColumn('الاسم', flex: 28),
            BoraqTableColumn('رقم الهاتف', flex: 22),
            BoraqTableColumn('الدور', flex: 16),
            BoraqTableColumn('الحالة', flex: 16),
            BoraqTableColumn('إجراءات', flex: 10),
          ],
          rows: [
            for (final member in ref.watch(visibleStaffProvider))
              BoraqTableRow(
                key: ValueKey(member.id),
                cells: [
                  BoraqCell(member.name),
                  BoraqCell(
                    member.phone == null
                        ? 'غير مسجل'
                        : BoraqFormat.ltr(member.phone!),
                    style: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
                  ),
                  BoraqBadge(
                    label: staffRoleLabel(member.role),
                    tone: member.role == StaffRole.employee
                        ? BoraqTone.info
                        : BoraqTone.accent,
                  ),
                  BoraqBadge(
                    label: member.isActive ? 'نشط' : 'متوقف',
                    tone: member.isActive ? BoraqTone.success : BoraqTone.error,
                    showDot: true,
                    verticalPadding: 4,
                  ),
                  BoraqRowAction(
                    key: ValueKey('edit-${member.id}'),
                    icon: Icons.edit_outlined,
                    tooltip: 'تعديل حساب ${member.name}',
                    onPressed: () => _showForm(context, ref, member),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
