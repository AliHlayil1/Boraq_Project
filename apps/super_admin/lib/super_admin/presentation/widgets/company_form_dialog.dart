import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import 'package:boraq_shared/core/forms/boraq_text_field.dart';
import 'package:boraq_shared/core/forms/form_submission.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_dialog.dart';
import 'package:boraq_shared/core/widgets/boraq_form_actions.dart';
import 'package:boraq_shared/core/widgets/boraq_form_fields.dart';

import '../../domain/company.dart';
import 'admin_fields.dart';
import 'company_labels.dart';

/// Adds a company with its first admin, or edits [company]. Closes with true
/// once saved.
class CompanyFormDialog extends StatefulWidget {
  const CompanyFormDialog.create({super.key, required this.onCreate})
    : company = null,
      onSave = null;

  const CompanyFormDialog.edit({
    super.key,
    required Company this.company,
    required this.onSave,
  }) : onCreate = null;

  final Company? company;
  final Future<void> Function(CompanyDetails details, NewCompanyAdmin admin)?
  onCreate;
  final Future<void> Function(CompanyDetails details)? onSave;

  @override
  State<CompanyFormDialog> createState() => _CompanyFormDialogState();
}

class _CompanyFormDialogState extends State<CompanyFormDialog>
    with FormSubmission<CompanyFormDialog> {
  late final _form = FormGroup({
    'name': FormControl<String>(
      value: widget.company?.name,
      validators: [Validators.required],
    ),
    'city': FormControl<String>(value: widget.company?.city),
    'phone': FormControl<String>(value: widget.company?.phone),
    if (widget.company == null) ...AdminFields.controls(),
  });

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  @override
  String describeFailure(Object error) => describePlatformFailure(error);

  Future<void> _submit() async {
    if (_form.invalid) {
      _form.markAllAsTouched();
      return;
    }
    final details = CompanyDetails(
      name: _form.control('name').value as String,
      city: _form.control('city').value as String?,
      phone: _form.control('phone').value as String?,
    );
    final isSaved = await submit(
      () => widget.company == null
          ? widget.onCreate!(details, AdminFields.read(_form))
          : widget.onSave!(details),
    );
    if (isSaved && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.company == null;
    return ReactiveForm(
      formGroup: _form,
      child: BoraqDialog(
        title: isNew ? 'إضافة شركة نقل' : 'تعديل بيانات الشركة',
        onClose: isBusy ? null : () => Navigator.pop(context),
        children: [
          BoraqLabelled(
            label: 'اسم الشركة',
            child: BoraqTextField<String>(
              key: const ValueKey('company-name'),
              formControlName: 'name',
              hintText: 'مثال: شركة قاسيون للنقل',
            ),
          ),
          BoraqFieldGrid(
            fields: [
              BoraqLabelled(
                label: 'المدينة (اختياري)',
                child: BoraqTextField<String>(
                  key: const ValueKey('company-city'),
                  formControlName: 'city',
                ),
              ),
              BoraqLabelled(
                label: 'رقم الهاتف (اختياري)',
                child: BoraqTextField<String>(
                  key: const ValueKey('company-phone'),
                  formControlName: 'phone',
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                ),
              ),
            ],
          ),
          if (isNew) ...[
            const Divider(),
            const BoraqSectionTitle(
              title: 'مدير الشركة',
              subtitle: 'يدير بيانات شركته وينشئ حسابات فريقها.',
            ),
            const AdminFields(),
          ],
          BoraqFormActions(
            submitKey: const ValueKey('submit-company'),
            submitLabel: isNew ? 'إضافة الشركة' : 'حفظ التعديلات',
            isBusy: isBusy,
            failure: failure,
            onSubmit: _submit,
          ),
        ],
      ),
    );
  }
}
