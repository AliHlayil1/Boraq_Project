import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/navigation/admin_destination.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_admin_shell.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_badge.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_filter_tabs.dart';
import 'package:boraq_shared/core/widgets/boraq_list_card.dart';
import 'package:boraq_shared/core/widgets/boraq_page_header.dart';
import 'package:boraq_shared/core/widgets/boraq_period_menu.dart';
import 'package:boraq_shared/core/widgets/boraq_summary_grid.dart';
import 'package:boraq_shared/core/widgets/boraq_table.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_shared/features/bookings/presentation/booking_labels.dart';

import '../domain/entities/payment_record.dart';
import 'payments_providers.dart';

class PaymentsScreen extends ConsumerWidget {
  const PaymentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BoraqPage(
      child: BoraqAsyncView(
        value: ref.watch(paymentsProvider),
        onRetry: () => ref.invalidate(paymentsProvider),
        builder: (overview) => _content(ref, overview),
      ),
    );
  }

  Widget _content(WidgetRef ref, PaymentsOverview overview) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.lg,
      children: [
        BoraqPageHeader(
          title: 'المدفوعات',
          subtitle: 'دفعات الحجوزات وحالتها. يجري الدفع والاسترداد من الحجز.',
          isDemo: overview.isDemo,
          actions: const [],
        ),
        BoraqSummaryGrid(
          cards: [
            BoraqSummaryCard(
              title: 'مبالغ مدفوعة',
              value: BoraqFormat.syp(overview.total(PaymentStatus.paid)),
              icon: Icons.payments_outlined,
              iconBackground: BoraqColors.successContainer,
              iconColor: BoraqColors.onSuccessContainer,
            ),
            BoraqSummaryCard(
              title: 'بانتظار الدفع',
              value: BoraqFormat.syp(overview.total(PaymentStatus.pending)),
              icon: Icons.hourglass_top_outlined,
              iconBackground: BoraqColors.warningContainer,
              iconColor: BoraqColors.onWarningContainer,
            ),
            BoraqSummaryCard(
              title: 'مبالغ مُستردة',
              value: BoraqFormat.syp(overview.total(PaymentStatus.refunded)),
              icon: Icons.assignment_return_outlined,
              iconBackground: BoraqColors.secondaryContainer,
              iconColor: BoraqColors.onSecondaryContainer,
            ),
            BoraqSummaryCard(
              title: 'محاولات لم تكتمل',
              value: BoraqFormat.syp(overview.total(PaymentStatus.failed)),
              icon: Icons.money_off_outlined,
              iconBackground: BoraqColors.errorContainer,
              iconColor: BoraqColors.onErrorContainer,
            ),
          ],
        ),
        BoraqListCard(
          title: 'سجل الدفعات',
          subtitle: 'لكل محاولة دفع سجل مستقل',
          filters: [
            const BoraqPeriodMenu(destination: AdminDestination.payments),
            BoraqFilterTabs(
              keyPrefix: 'payment-filter',
              values: PaymentStatus.values,
              labelOf: paymentStatusLabel,
              selected: ref.watch(paymentStatusFilterProvider),
              onChanged: ref.read(paymentStatusFilterProvider.notifier).show,
            ),
          ],
          empty: overview.records.isEmpty
              ? const BoraqEmptyState(
                  icon: Icons.payments_outlined,
                  title: 'لا توجد دفعات في هذه الفترة',
                  message: 'تظهر هنا دفعات الحجوزات. اختر فترة أطول.',
                )
              : const BoraqEmptyState(
                  icon: Icons.payments_outlined,
                  title: 'لا توجد دفعات مطابقة للتصفية الحالية',
                  message: 'غيّر حالة الدفعة أو كلمات البحث لعرض النتائج.',
                ),
          minWidth: 880,
          columns: const [
            BoraqTableColumn('رقم الدفعة', flex: 14),
            BoraqTableColumn('الحجز والمسافر', flex: 22),
            BoraqTableColumn('المسار', flex: 18),
            BoraqTableColumn('طريقة الدفع', flex: 13),
            BoraqTableColumn('التاريخ', flex: 18),
            BoraqTableColumn('المبلغ', flex: 16),
            BoraqTableColumn('الحالة', flex: 15),
          ],
          rows: [
            for (final record in ref.watch(visiblePaymentsProvider))
              _row(record),
          ],
        ),
      ],
    );
  }

  BoraqTableRow _row(PaymentRecord record) {
    final payment = record.payment;
    final body = BoraqText.bodyMd.on(BoraqColors.onSurface);
    return BoraqTableRow(
      key: ValueKey(payment.id),
      cells: [
        Tooltip(
          message: payment.id,
          child: BoraqCell(
            // The start of the id is enough to tell payments apart.
            BoraqFormat.ltr(payment.id.split('-').first),
            style: BoraqText.monoMd.on(BoraqColors.primary),
          ),
        ),
        BoraqCell(
          record.passengerName,
          detail: BoraqFormat.ltr(record.bookingReference),
        ),
        BoraqCell(record.route, style: body),
        BoraqCell(paymentMethodLabel(payment.method), style: body),
        BoraqCell(
          BoraqFormat.date(payment.createdAt),
          detail: BoraqFormat.time(payment.createdAt),
          style: body,
        ),
        BoraqCell(BoraqFormat.syp(payment.amountSyp)),
        BoraqBadge(
          label: paymentStatusLabel(payment.status),
          tone: paymentStatusTone(payment.status),
          showDot: true,
          verticalPadding: 4,
        ),
      ],
    );
  }
}
