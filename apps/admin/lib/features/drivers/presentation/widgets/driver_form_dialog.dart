import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import 'package:boraq_shared/core/forms/boraq_switch_field.dart';
import 'package:boraq_shared/core/forms/boraq_text_field.dart';
import 'package:boraq_shared/core/forms/form_submission.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_dialog.dart';
import 'package:boraq_shared/core/widgets/boraq_form_fields.dart';

import '../../domain/entities/driver.dart';
import '../../domain/entities/driver_draft.dart';

/// Adds a driver, or edits [driver]. Closes with true once saved.
class DriverFormDialog extends StatefulWidget {
  const DriverFormDialog({super.key, required this.onSubmit, this.driver});

  final Driver? driver;
  final Future<void> Function(DriverDraft draft) onSubmit;

  @override
  State<DriverFormDialog> createState() => _DriverFormDialogState();
}

class _DriverFormDialogState extends State<DriverFormDialog>
    with FormSubmission<DriverFormDialog> {
  late final _form = FormGroup({
    'name': FormControl<String>(
      value: widget.driver?.name,
      validators: [Validators.required],
    ),
    'phone': FormControl<String>(
      value: widget.driver?.phone,
      validators: [Validators.required],
    ),
    'license': FormControl<String>(value: widget.driver?.licenseNumber),
    'isActive': FormControl<bool>(value: widget.driver?.isActive ?? true),
  });

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  @override
  String describeFailure(Object error) => switch (error) {
    DriverChangeNotAllowedException() =>
      'لا يملك حسابك صلاحية تنفيذ هذا التغيير',
    _ => 'تعذّر حفظ بيانات السائق، يرجى المحاولة مجدداً',
  };

  Future<void> _submit() async {
    if (_form.invalid) {
      _form.markAllAsTouched();
      return;
    }
    final draft = DriverDraft(
      name: _form.control('name').value as String,
      phone: _form.control('phone').value as String,
      licenseNumber: _form.control('license').value as String?,
      isActive: _form.control('isActive').value as bool,
    );
    final isSaved = await submit(() => widget.onSubmit(draft));
    if (isSaved && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final driver = widget.driver;
    return ReactiveForm(
      formGroup: _form,
      child: BoraqDialog(
        title: driver == null ? 'إضافة سائق جديد' : 'تعديل بيانات السائق',
        onClose: isBusy ? null : () => Navigator.pop(context),
        children: [
          BoraqLabelled(
            label: 'الاسم الكامل',
            child: BoraqTextField<String>(
              key: const ValueKey('driver-name'),
              formControlName: 'name',
            ),
          ),
          BoraqFieldGrid(
            fields: [
              BoraqLabelled(
                label: 'رقم الهاتف',
                child: BoraqTextField<String>(
                  key: const ValueKey('driver-phone'),
                  formControlName: 'phone',
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                ),
              ),
              BoraqLabelled(
                label: 'رقم رخصة القيادة (اختياري)',
                child: BoraqTextField<String>(
                  key: const ValueKey('driver-license'),
                  formControlName: 'license',
                  textDirection: TextDirection.ltr,
                ),
              ),
            ],
          ),
          if (driver != null)
            const BoraqSwitchField(
              key: ValueKey('driver-active'),
              formControlName: 'isActive',
              label: 'السائق نشط',
              note:
                  'لا يمكن إسناد رحلات جديدة إلى سائق متوقف. تبقى رحلاته '
                  'المجدولة كما هي.',
            ),
          if (failure case final failure?)
            Text(failure, style: BoraqText.bodySm.on(BoraqColors.error)),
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
                key: const ValueKey('submit-driver'),
                onPressed: isBusy ? null : _submit,
                child: Text(driver == null ? 'حفظ وإضافة' : 'حفظ التعديلات'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
