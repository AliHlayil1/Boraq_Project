import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/forms/boraq_text_field.dart';
import 'package:boraq_shared/core/forms/form_submission.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_card_grid.dart';
import 'package:boraq_shared/core/widgets/boraq_dialog.dart';
import 'package:boraq_shared/core/widgets/boraq_fact.dart';
import 'package:boraq_shared/features/trips/domain/entities/trip.dart';
import 'package:boraq_shared/features/trips/presentation/widgets/trip_status_badge.dart';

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
    return BoraqDialog(
      title: 'تفاصيل الرحلة ${BoraqFormat.ltr(trip.reference)}',
      badge: TripStatusBadge(status: trip.status),
      onClose: () => Navigator.pop(context),
      maxWidth: 640,
      children: [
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

class _ExpenseFormState extends State<_ExpenseForm>
    with FormSubmission<_ExpenseForm> {
  final _form = FormGroup({
    'type': FormControl<String>(validators: [Validators.required]),
    'amount': FormControl<int>(
      validators: [Validators.required, Validators.min(1)],
    ),
    'description': FormControl<String>(validators: [Validators.required]),
  });

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  @override
  String describeFailure(Object error) =>
      'تعذّر حفظ المصروف، يرجى المحاولة مجدداً';

  Future<void> _submit() async {
    if (_form.invalid) {
      _form.markAllAsTouched();
      return;
    }
    final expense = TripExpense(
      type: (_form.control('type').value as String).trim(),
      amountSyp: _form.control('amount').value as int,
      description: (_form.control('description').value as String).trim(),
      recordedOn: widget.today,
    );
    final isSaved = await submit(() => widget.onSubmit(expense));
    if (isSaved && mounted) _form.reset();
  }

  @override
  Widget build(BuildContext context) {
    String amountMessage(Object _) => 'أدخل مبلغاً أكبر من صفر';
    return ReactiveForm(
      formGroup: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: BoraqSpacing.sm,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: BoraqSpacing.sm,
            children: [
              Expanded(
                child: BoraqTextField<String>(
                  key: const ValueKey('expense-type'),
                  formControlName: 'type',
                  hintText: 'نوع المصروف',
                ),
              ),
              Expanded(
                child: BoraqTextField<int>(
                  key: const ValueKey('expense-amount'),
                  formControlName: 'amount',
                  hintText: 'المبلغ',
                  suffixText: 'ل.س',
                  validationMessages: {
                    ValidationMessage.required: amountMessage,
                    ValidationMessage.min: amountMessage,
                  },
                ),
              ),
            ],
          ),
          BoraqTextField<String>(
            key: const ValueKey('expense-description'),
            formControlName: 'description',
            hintText: 'وصف المصروف',
          ),
          if (failure case final failure?)
            Text(failure, style: BoraqText.bodySm.on(BoraqColors.error)),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton.icon(
              key: const ValueKey('add-expense'),
              onPressed: isBusy ? null : _submit,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('تسجيل المصروف'),
            ),
          ),
        ],
      ),
    );
  }
}
