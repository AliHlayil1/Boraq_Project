import 'package:material_ui/material_ui.dart';

import '../../../../core/formatting/amount_input_formatter.dart';
import '../../../../core/formatting/boraq_formatters.dart';
import '../../../../core/theme/boraq_theme.dart';
import '../../../../core/widgets/boraq_card.dart';
import '../../../../core/widgets/boraq_card_grid.dart';
import '../../../../core/widgets/boraq_fact.dart';
import '../../domain/entities/trip.dart';
import 'trip_status_badge.dart';

/// Shows a trip with its rest stops, and records its expenses.
class TripDetailsDialog extends StatefulWidget {
  const TripDetailsDialog({
    super.key,
    required this.trip,
    required this.today,
    required this.onAddExpense,
  });

  final Trip trip;

  /// The record date given to new expenses.
  final DateTime today;

  /// Null for staff who may not see expenses.
  final Future<void> Function(TripExpense expense)? onAddExpense;

  @override
  State<TripDetailsDialog> createState() => _TripDetailsDialogState();
}

class _TripDetailsDialogState extends State<TripDetailsDialog> {
  late var _expenses = widget.trip.expenses;

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final onAddExpense = widget.onAddExpense;
    return Dialog(
      backgroundColor: BoraqColors.surface,
      insetPadding: const EdgeInsets.all(BoraqSpacing.md),
      shape: const RoundedRectangleBorder(
        borderRadius: BoraqRadius.card,
        side: BorderSide(color: BoraqColors.outlineVariant),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(BoraqSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: BoraqSpacing.md,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 12,
                      runSpacing: BoraqSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'تفاصيل الرحلة ${BoraqFormat.ltr(trip.reference)}',
                          style: BoraqText.titleLg.on(BoraqColors.onSurface),
                        ),
                        TripStatusBadge(status: trip.status),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('close-details'),
                    tooltip: 'إغلاق النافذة',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 20),
                    color: BoraqColors.onSurfaceVariant,
                  ),
                ],
              ),
              const Divider(),
              _Facts(trip: trip),
              const Divider(),
              _RestStops(stops: trip.restStops),
              if (onAddExpense != null) ...[
                const Divider(),
                _Expenses(expenses: _expenses),
                _ExpenseForm(
                  today: widget.today,
                  onSubmit: (expense) async {
                    await onAddExpense(expense);
                    if (!mounted) return;
                    setState(() => _expenses = [..._expenses, expense]);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context) {
    return BoraqCardGrid(
      columnsFor: (width) => width >= 440 ? 3 : 2,
      children: [
        for (final (label, value) in [
          ('المسار', '${trip.origin} – ${trip.destination}'),
          ('الانطلاق', BoraqFormat.dateAndTime(trip.departureAt)),
          ('الوصول المتوقع', BoraqFormat.dateAndTime(trip.arrivalAt)),
          ('الحافلة', '${trip.bus.plate} • ${trip.bus.name}'),
          ('السائق', trip.driver.name),
          ('المعاون', trip.assistant.name),
          ('سعر التذكرة', BoraqFormat.syp(trip.priceSyp)),
          ('المقاعد المحجوزة', '${trip.bookedSeats} من ${trip.bus.seatCount}'),
        ])
          BoraqFact(
            label: label,
            value: value,
            style: BoraqText.labelLg.on(BoraqColors.onSurface),
          ),
      ],
    );
  }
}

class _RestStops extends StatelessWidget {
  const _RestStops({required this.stops});

  final List<RestStop> stops;

  @override
  Widget build(BuildContext context) {
    final style = BoraqText.bodyMd.on(BoraqColors.onSurface);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: BoraqSpacing.xs,
      children: [
        const BoraqSectionTitle(title: 'محطات الاستراحة'),
        if (stops.isEmpty)
          Text(
            'لا توجد محطات استراحة',
            style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
          ),
        for (final stop in stops)
          Text('${stop.name} • ${stop.duration.inMinutes} دقيقة', style: style),
      ],
    );
  }
}

class _Expenses extends StatelessWidget {
  const _Expenses({required this.expenses});

  final List<TripExpense> expenses;

  @override
  Widget build(BuildContext context) {
    final total = expenses.fold(0, (sum, expense) => sum + expense.amountSyp);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.sm,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: BoraqSpacing.md,
          children: [
            const BoraqSectionTitle(title: 'مصاريف الرحلة'),
            Text(
              'الإجمالي: ${BoraqFormat.syp(total)}',
              style: BoraqText.labelLg.on(BoraqColors.primary),
            ),
          ],
        ),
        for (final expense in expenses)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: BoraqSpacing.md,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      expense.description,
                      style: BoraqText.bodyMd.on(BoraqColors.onSurface),
                    ),
                    Text(
                      '${expense.type} • '
                      '${BoraqFormat.date(expense.recordedOn)}',
                      style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Text(
                BoraqFormat.syp(expense.amountSyp),
                style: BoraqText.labelLg.on(BoraqColors.onSurface),
              ),
            ],
          ),
      ],
    );
  }
}

class _ExpenseForm extends StatefulWidget {
  const _ExpenseForm({required this.today, required this.onSubmit});

  final DateTime today;
  final Future<void> Function(TripExpense expense) onSubmit;

  @override
  State<_ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<_ExpenseForm> {
  final _type = TextEditingController();
  final _amount = TextEditingController();
  final _description = TextEditingController();
  var _showErrors = false;
  var _isBusy = false;
  var _hasFailed = false;

  @override
  void dispose() {
    _type.dispose();
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final expense = TripExpense(
      type: _type.text.trim(),
      amountSyp: AmountInputFormatter.parse(_amount.text),
      description: _description.text.trim(),
      recordedOn: widget.today,
    );
    if (!expense.isValid) {
      setState(() => _showErrors = true);
      return;
    }
    setState(() {
      _isBusy = true;
      _hasFailed = false;
    });
    try {
      await widget.onSubmit(expense);
      _type.clear();
      _amount.clear();
      _description.clear();
      _showErrors = false;
    } catch (error, stackTrace) {
      debugPrint('Saving expense failed: $error\n$stackTrace');
      _hasFailed = true;
    }
    if (mounted) setState(() => _isBusy = false);
  }

  Widget _field(
    String key,
    TextEditingController controller,
    String hint, {
    bool isAmount = false,
  }) {
    final isInvalid = isAmount
        ? AmountInputFormatter.parse(controller.text) <= 0
        : controller.text.trim().isEmpty;
    return TextField(
      key: ValueKey(key),
      controller: controller,
      onChanged: (_) => setState(() {}),
      keyboardType: isAmount ? TextInputType.number : null,
      inputFormatters: isAmount ? const [AmountInputFormatter()] : null,
      style: BoraqText.bodyMd.on(BoraqColors.onSurface),
      decoration: InputDecoration(
        hintText: hint,
        suffixText: isAmount ? 'ل.س' : null,
        errorText: _showErrors && isInvalid
            ? (isAmount ? 'أدخل مبلغاً أكبر من صفر' : 'هذا الحقل مطلوب')
            : null,
        errorMaxLines: 2,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.sm,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: BoraqSpacing.sm,
          children: [
            Expanded(child: _field('expense-type', _type, 'نوع المصروف')),
            Expanded(
              child: _field(
                'expense-amount',
                _amount,
                'المبلغ',
                isAmount: true,
              ),
            ),
          ],
        ),
        _field('expense-description', _description, 'وصف المصروف'),
        if (_hasFailed)
          Text(
            'تعذّر حفظ المصروف، يرجى المحاولة مجدداً',
            style: BoraqText.bodySm.on(BoraqColors.error),
          ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: FilledButton.icon(
            key: const ValueKey('add-expense'),
            onPressed: _isBusy ? null : _submit,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('تسجيل المصروف'),
          ),
        ),
      ],
    );
  }
}
