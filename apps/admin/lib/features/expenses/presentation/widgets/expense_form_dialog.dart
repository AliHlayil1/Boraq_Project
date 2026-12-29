import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/forms/boraq_dropdown_field.dart';
import 'package:boraq_shared/core/forms/boraq_text_field.dart';
import 'package:boraq_shared/core/forms/form_submission.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_day_button.dart';
import 'package:boraq_shared/core/widgets/boraq_dialog.dart';
import 'package:boraq_shared/core/widgets/boraq_form_actions.dart';
import 'package:boraq_shared/core/widgets/boraq_form_fields.dart';
import 'package:boraq_shared/features/trips/domain/entities/trip.dart'
    show TripExpense;

import '../../domain/entities/expense_record.dart';
import '../expenses_providers.dart';

String _describeFailure(Object error) => error is ExpenseNotFoundException
    ? 'لم يعد المصروف موجوداً أو لا يملك حسابك صلاحية تغييره'
    : 'تعذّر حفظ التغيير، يرجى المحاولة مجدداً';

/// Records an expense today, or corrects [record]. Closes with true once saved.
class ExpenseFormDialog extends ConsumerStatefulWidget {
  const ExpenseFormDialog({super.key, required this.today, this.record});

  final DateTime today;
  final ExpenseRecord? record;

  @override
  ConsumerState<ExpenseFormDialog> createState() => _ExpenseFormDialogState();
}

class _ExpenseFormDialogState extends ConsumerState<ExpenseFormDialog>
    with FormSubmission<ExpenseFormDialog> {
  static const _horizon = Duration(days: 365);

  late var _day = DateUtils.dateOnly(widget.today);
  late final _form = FormGroup({
    if (widget.record == null)
      'trip': FormControl<String>(validators: [Validators.required]),
    'type': FormControl<String>(
      value: widget.record?.expense.type,
      validators: [Validators.required],
    ),
    'amount': FormControl<int>(
      value: widget.record?.expense.amountSyp,
      validators: [Validators.required, Validators.min(1)],
    ),
    'description': FormControl<String>(
      value: widget.record?.expense.description,
      validators: [Validators.required],
    ),
  });

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  @override
  String describeFailure(Object error) => _describeFailure(error);

  Future<void> _pickDay() async {
    final day = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: widget.today.subtract(_horizon),
      lastDate: widget.today.add(_horizon),
    );
    if (day == null || !mounted) return;
    // The chosen trip belongs to the other day.
    _form.control('trip').reset();
    setState(() => _day = day);
  }

  Future<void> _submit() async {
    if (_form.invalid) {
      _form.markAllAsTouched();
      return;
    }
    final record = widget.record;
    final expense = TripExpense(
      type: _form.control('type').value as String,
      amountSyp: _form.control('amount').value as int,
      description: _form.control('description').value as String,
      recordedOn: record?.expense.recordedOn ?? widget.today,
    );
    final expenses = ref.read(expensesProvider.notifier);
    final isSaved = await submit(
      () => record == null
          ? expenses.add(_form.control('trip').value as String, expense)
          : expenses.save(record, expense),
    );
    if (isSaved && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final record = widget.record;
    String amountMessage(Object _) => 'أدخل مبلغاً أكبر من صفر';
    return ReactiveForm(
      formGroup: _form,
      child: BoraqDialog(
        title: record == null ? 'تسجيل مصروف جديد' : 'تعديل المصروف',
        onClose: isBusy ? null : () => Navigator.pop(context),
        children: [
          if (record == null)
            _tripChoice()
          else
            Text(
              'الرحلة ${BoraqFormat.ltr(record.trip.reference)} • '
              '${record.trip.route}',
              style: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
            ),
          BoraqFieldGrid(
            fields: [
              BoraqLabelled(
                label: 'نوع المصروف',
                child: BoraqTextField<String>(
                  key: const ValueKey('expense-type'),
                  formControlName: 'type',
                ),
              ),
              BoraqLabelled(
                label: 'المبلغ',
                child: BoraqTextField<int>(
                  key: const ValueKey('expense-amount'),
                  formControlName: 'amount',
                  suffixText: 'ل.س',
                  validationMessages: {
                    ValidationMessage.required: amountMessage,
                    ValidationMessage.min: amountMessage,
                  },
                ),
              ),
            ],
          ),
          BoraqLabelled(
            label: 'الوصف',
            child: BoraqTextField<String>(
              key: const ValueKey('expense-description'),
              formControlName: 'description',
            ),
          ),
          BoraqFormActions(
            submitKey: const ValueKey('submit-expense'),
            submitLabel: record == null ? 'تسجيل المصروف' : 'حفظ التعديلات',
            isBusy: isBusy,
            failure: failure,
            onSubmit: _submit,
          ),
        ],
      ),
    );
  }

  Widget _tripChoice() {
    final trips = ref.watch(expenseTripsProvider(_day));
    final byId = {for (final trip in trips.value ?? const []) trip.id: trip};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: BoraqSpacing.sm,
      children: [
        BoraqDayButton(
          key: const ValueKey('expense-day'),
          day: _day,
          onPressed: _pickDay,
        ),
        if (trips.hasError)
          Row(
            spacing: BoraqSpacing.sm,
            children: [
              Expanded(
                child: Text(
                  'تعذّر تحميل رحلات هذا اليوم',
                  style: BoraqText.bodySm.on(BoraqColors.error),
                ),
              ),
              TextButton(
                onPressed: () => ref.invalidate(expenseTripsProvider(_day)),
                child: const Text('إعادة المحاولة'),
              ),
            ],
          )
        else if (trips.isLoading)
          const LinearProgressIndicator()
        else
          BoraqDropdownField<String>(
            key: const ValueKey('expense-trip'),
            formControlName: 'trip',
            label: 'الرحلة',
            options: [for (final trip in trips.value!) trip.id],
            labelOf: (id) => switch (byId[id]) {
              null => '',
              final trip =>
                '${BoraqFormat.time(trip.departureAt)} • ${trip.route} • '
                    '${BoraqFormat.ltr(trip.reference)}',
            },
          ),
      ],
    );
  }
}

/// Asks before [record] is deleted for good. Closes with true once deleted.
class DeleteExpenseDialog extends ConsumerStatefulWidget {
  const DeleteExpenseDialog({super.key, required this.record});

  final ExpenseRecord record;

  @override
  ConsumerState<DeleteExpenseDialog> createState() =>
      _DeleteExpenseDialogState();
}

class _DeleteExpenseDialogState extends ConsumerState<DeleteExpenseDialog>
    with FormSubmission<DeleteExpenseDialog> {
  @override
  String describeFailure(Object error) => _describeFailure(error);

  Future<void> _delete() async {
    final isDeleted = await submit(
      () => ref.read(expensesProvider.notifier).delete(widget.record),
    );
    if (isDeleted && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final expense = widget.record.expense;
    return BoraqDialog(
      title: 'حذف المصروف',
      onClose: isBusy ? null : () => Navigator.pop(context),
      maxWidth: 480,
      children: [
        Text(
          'يُحذف «${expense.description}» بمبلغ '
          '${BoraqFormat.syp(expense.amountSyp)} نهائياً من مصاريف الرحلة '
          '${BoraqFormat.ltr(widget.record.trip.reference)}.',
          style: BoraqText.bodyMd.on(BoraqColors.onSurface),
        ),
        BoraqFormActions(
          submitKey: const ValueKey('submit-delete'),
          submitLabel: 'حذف المصروف',
          isBusy: isBusy,
          failure: failure,
          onSubmit: _delete,
          isDestructive: true,
        ),
      ],
    );
  }
}
