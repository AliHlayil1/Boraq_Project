import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../../core/forms/boraq_form_field.dart';
import '../../../../core/forms/boraq_text_field.dart';
import '../../../../core/forms/form_submission.dart';
import '../../../../core/seating/seat_layout.dart';
import '../../../../core/theme/boraq_theme.dart';
import '../../../../core/widgets/boraq_dialog.dart';
import '../../../../core/widgets/boraq_form_fields.dart';
import '../../domain/entities/bus.dart';
import '../../domain/entities/bus_draft.dart';
import 'seat_layout_editor.dart';

/// Adds a bus, or edits [bus]. Closes with true once saved.
class BusFormDialog extends StatefulWidget {
  const BusFormDialog({super.key, required this.onSubmit, this.bus});

  final Bus? bus;
  final Future<void> Function(BusDraft draft) onSubmit;

  @override
  State<BusFormDialog> createState() => _BusFormDialogState();
}

class _BusFormDialogState extends State<BusFormDialog>
    with FormSubmission<BusFormDialog> {
  late final _form = FormGroup({
    'name': FormControl<String>(
      value: widget.bus?.name,
      validators: [Validators.required],
    ),
    'plate': FormControl<String>(
      value: widget.bus?.plate,
      validators: [Validators.required],
    ),
    'layout': FormControl<SeatLayout>(
      value:
          widget.bus?.layout ??
          SeatLayout.fromTemplate(SeatTemplate.twoTwo, rows: 11),
      validators: [
        Validators.delegate(
          (control) => (control.value as SeatLayout).seats.isEmpty
              ? {ValidationMessage.required: true}
              : null,
        ),
      ],
    ),
    'isActive': FormControl<bool>(value: widget.bus?.isActive ?? true),
  });

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  @override
  String describeFailure(Object error) => switch (error) {
    BusRefusedException(refusal: BusRefusal.plateTaken) =>
      'توجد حافلة أخرى برقم اللوحة نفسه',
    BusRefusedException(refusal: BusRefusal.notAllowed) =>
      'لا يملك حسابك صلاحية تنفيذ هذا التغيير',
    _ => 'تعذّر حفظ الحافلة، يرجى المحاولة مجدداً',
  };

  Future<void> _submit() async {
    if (_form.invalid) {
      _form.markAllAsTouched();
      return;
    }
    final draft = BusDraft(
      name: _form.control('name').value as String,
      plate: _form.control('plate').value as String,
      layout: _form.control('layout').value as SeatLayout,
      isActive: _form.control('isActive').value as bool,
    );
    final isSaved = await submit(() => widget.onSubmit(draft));
    if (isSaved && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final bus = widget.bus;
    final note = BoraqText.bodySm.on(BoraqColors.onSurfaceVariant);
    final errorStyle = BoraqText.bodySm.on(BoraqColors.error);
    return ReactiveForm(
      formGroup: _form,
      child: BoraqDialog(
        title: bus == null ? 'إضافة حافلة جديدة' : 'تعديل الحافلة ${bus.plate}',
        onClose: isBusy ? null : () => Navigator.pop(context),
        children: [
          BoraqFieldGrid(
            fields: [
              BoraqLabelled(
                label: 'اسم الحافلة',
                child: BoraqTextField<String>(
                  key: const ValueKey('bus-name'),
                  formControlName: 'name',
                ),
              ),
              BoraqLabelled(
                label: 'رقم اللوحة',
                child: BoraqTextField<String>(
                  key: const ValueKey('bus-plate'),
                  formControlName: 'plate',
                ),
              ),
            ],
          ),
          if (bus != null)
            Row(
              spacing: BoraqSpacing.md,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'الحافلة نشطة',
                        style: BoraqText.labelLg.on(BoraqColors.onSurface),
                      ),
                      Text(
                        'لا يمكن جدولة رحلات جديدة لحافلة متوقفة. تبقى رحلاتها '
                        'المجدولة كما هي.',
                        style: note,
                      ),
                    ],
                  ),
                ),
                BoraqFormField<bool, bool>(
                  formControlName: 'isActive',
                  builder: (field) => Switch(
                    key: const ValueKey('bus-active'),
                    value: field.value!,
                    onChanged: field.didChange,
                  ),
                ),
              ],
            ),
          const Divider(),
          BoraqFormField<SeatLayout, SeatLayout>(
            formControlName: 'layout',
            validationMessages: {
              ValidationMessage.required: (_) => 'أضف مقعداً واحداً على الأقل',
            },
            builder: (field) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: BoraqSpacing.md,
              children: [
                SeatLayoutEditor(
                  layout: field.value!,
                  onChanged: field.didChange,
                ),
                if (field.errorText case final error?)
                  Text(error, style: errorStyle),
              ],
            ),
          ),
          if (bus != null)
            Text(
              'يشمل تغيير المخطط الرحلات المجدولة التي لم تُحجز مقاعدها بعد. '
              'الرحلات التي عليها حجوزات تحتفظ بمخططها.',
              style: note,
            ),
          if (failure case final failure?) Text(failure, style: errorStyle),
          const Divider(),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: BoraqSpacing.sm,
            runSpacing: BoraqSpacing.sm,
            children: [
              OutlinedButton(
                onPressed: isBusy ? null : () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                key: const ValueKey('submit-bus'),
                onPressed: isBusy ? null : _submit,
                child: Text(bus == null ? 'حفظ وإضافة' : 'حفظ التعديلات'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
