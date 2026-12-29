import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/navigation/admin_destination.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_admin_shell.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_list_card.dart';
import 'package:boraq_shared/core/widgets/boraq_notice.dart';
import 'package:boraq_shared/core/widgets/boraq_page_header.dart';
import 'package:boraq_shared/core/widgets/boraq_period_menu.dart';
import 'package:boraq_shared/core/widgets/boraq_row_action.dart';
import 'package:boraq_shared/core/widgets/boraq_summary_grid.dart';
import 'package:boraq_shared/core/widgets/boraq_table.dart';

import '../domain/entities/expense_record.dart';
import 'expenses_providers.dart';
import 'widgets/expense_form_dialog.dart';

/// What the company's trips cost. Only the company admin gets here.
class ExpensesScreen extends ConsumerWidget {
  const ExpensesScreen({super.key});

  Future<void> _show(BuildContext context, Widget dialog, String notice) async {
    final isDone = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => dialog,
    );
    if (isDone == true && context.mounted) showBoraqNotice(context, notice);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BoraqPage(
      child: BoraqAsyncView(
        value: ref.watch(expensesProvider),
        onRetry: () => ref.invalidate(expensesProvider),
        builder: (overview) => _content(context, ref, overview),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    WidgetRef ref,
    ExpensesOverview overview,
  ) {
    final largest = overview.largestType;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.lg,
      children: [
        BoraqPageHeader(
          title: 'مصاريف الرحلات',
          subtitle: 'كل مصروف يتبع رحلة، ويُسجَّل بالليرة السورية.',
          isDemo: overview.isDemo,
          actions: [
            FilledButton.icon(
              key: const ValueKey('new-expense'),
              onPressed: () => _show(
                context,
                ExpenseFormDialog(today: overview.generatedAt),
                'تم تسجيل المصروف',
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('تسجيل مصروف جديد'),
            ),
          ],
        ),
        BoraqSummaryGrid(
          cards: [
            BoraqSummaryCard(
              title: 'إجمالي المصاريف',
              value: BoraqFormat.syp(overview.totalSyp),
              icon: Icons.receipt_long_outlined,
              iconBackground: BoraqColors.primaryContainer,
              iconColor: BoraqColors.primary,
            ),
            BoraqSummaryCard(
              title: 'عدد القيود',
              value: BoraqFormat.number(overview.records.length),
              icon: Icons.format_list_numbered,
              iconBackground: BoraqColors.secondaryContainer,
              iconColor: BoraqColors.onSecondaryContainer,
            ),
            BoraqSummaryCard(
              title: 'رحلات لها مصاريف',
              value: BoraqFormat.trips(overview.tripCount),
              icon: Icons.route_outlined,
              iconBackground: BoraqColors.accentContainer,
              iconColor: BoraqColors.onAccentContainer,
            ),
            BoraqSummaryCard(
              title: largest == null
                  ? 'النوع الأعلى كلفة'
                  : 'النوع الأعلى كلفة: ${largest.type}',
              value: largest == null ? '-' : BoraqFormat.syp(largest.totalSyp),
              icon: Icons.category_outlined,
              iconBackground: BoraqColors.warningContainer,
              iconColor: BoraqColors.onWarningContainer,
            ),
          ],
        ),
        BoraqListCard(
          title: 'سجل المصاريف',
          subtitle: 'بحسب تاريخ التسجيل',
          filters: const [
            BoraqPeriodMenu(destination: AdminDestination.expenses),
          ],
          empty: overview.records.isEmpty
              ? const BoraqEmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'لا توجد مصاريف في هذه الفترة',
                  message: 'سجّل مصروفاً جديداً أو اختر فترة أطول.',
                )
              : const BoraqEmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'لا توجد مصاريف مطابقة للبحث',
                  message: 'غيّر كلمات البحث لعرض النتائج.',
                ),
          minWidth: 820,
          columns: const [
            BoraqTableColumn('النوع', flex: 14),
            BoraqTableColumn('الوصف', flex: 30),
            BoraqTableColumn('الرحلة', flex: 20),
            BoraqTableColumn('تاريخ التسجيل', flex: 14),
            BoraqTableColumn('المبلغ', flex: 16),
            BoraqTableColumn('إجراءات', flex: 11),
          ],
          rows: [
            for (final record in ref.watch(visibleExpensesProvider))
              _row(context, overview, record),
          ],
        ),
      ],
    );
  }

  BoraqTableRow _row(
    BuildContext context,
    ExpensesOverview overview,
    ExpenseRecord record,
  ) {
    final expense = record.expense;
    final body = BoraqText.bodyMd.on(BoraqColors.onSurface);
    return BoraqTableRow(
      key: ValueKey(record.id),
      cells: [
        BoraqCell(expense.type),
        Tooltip(
          message: expense.description,
          child: BoraqCell(expense.description, style: body),
        ),
        BoraqCell(
          record.trip.route,
          detail: BoraqFormat.ltr(record.trip.reference),
          style: body,
        ),
        BoraqCell(BoraqFormat.date(expense.recordedOn), style: body),
        BoraqCell(BoraqFormat.syp(expense.amountSyp)),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BoraqRowAction(
              key: ValueKey('edit-${record.id}'),
              icon: Icons.edit_outlined,
              tooltip: 'تعديل المصروف',
              onPressed: () => _show(
                context,
                ExpenseFormDialog(today: overview.generatedAt, record: record),
                'تم حفظ تعديلات المصروف',
              ),
            ),
            BoraqRowAction(
              key: ValueKey('delete-${record.id}'),
              icon: Icons.delete_outline,
              tooltip: 'حذف المصروف',
              onPressed: () => _show(
                context,
                DeleteExpenseDialog(record: record),
                'تم حذف المصروف',
              ),
            ),
          ],
        ),
      ],
    );
  }
}
