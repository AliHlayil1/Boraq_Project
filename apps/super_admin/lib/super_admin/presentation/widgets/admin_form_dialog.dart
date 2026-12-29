import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import 'package:boraq_shared/core/forms/boraq_dropdown_field.dart';
import 'package:boraq_shared/core/forms/form_submission.dart';
import 'package:boraq_shared/core/widgets/boraq_dialog.dart';
import 'package:boraq_shared/core/widgets/boraq_form_actions.dart';

import '../../domain/company.dart';
import 'admin_fields.dart';
import 'company_labels.dart';

/// Creates an admin for one of [companies]. Closes with true once saved.
class AdminFormDialog extends StatefulWidget {
  const AdminFormDialog({
    super.key,
    required this.companies,
    required this.onCreate,
  });

  /// With only one, there is nothing to choose.
  final List<Company> companies;
  final Future<void> Function(String companyId, NewCompanyAdmin admin) onCreate;

  @override
  State<AdminFormDialog> createState() => _AdminFormDialogState();
}

class _AdminFormDialogState extends State<AdminFormDialog>
    with FormSubmission<AdminFormDialog> {
  late final _form = FormGroup({
    'company': FormControl<Company>(
      value: widget.companies.length == 1 ? widget.companies.single : null,
      validators: [Validators.required],
    ),
    ...AdminFields.controls(),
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
    final isSaved = await submit(
      () => widget.onCreate(
        (_form.control('company').value as Company).id,
        AdminFields.read(_form),
      ),
    );
    if (isSaved && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return ReactiveForm(
      formGroup: _form,
      child: BoraqDialog(
        title: 'إضافة مدير شركة',
        onClose: isBusy ? null : () => Navigator.pop(context),
        children: [
          BoraqDropdownField<Company>(
            key: const ValueKey('admin-company'),
            formControlName: 'company',
            label: 'الشركة',
            options: widget.companies,
            labelOf: (company) => company.name,
          ),
          const AdminFields(),
          BoraqFormActions(
            submitKey: const ValueKey('submit-admin'),
            submitLabel: 'إنشاء الحساب',
            isBusy: isBusy,
            failure: failure,
            onSubmit: _submit,
          ),
        ],
      ),
    );
  }
}
