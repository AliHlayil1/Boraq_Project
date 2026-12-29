import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import 'package:boraq_shared/core/forms/boraq_dropdown_field.dart';
import 'package:boraq_shared/core/forms/boraq_switch_field.dart';
import 'package:boraq_shared/core/forms/boraq_text_field.dart';
import 'package:boraq_shared/core/forms/form_submission.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_dialog.dart';
import 'package:boraq_shared/core/widgets/boraq_form_actions.dart';
import 'package:boraq_shared/core/widgets/boraq_form_fields.dart';

import '../../domain/entities/staff_member.dart';

String staffRoleLabel(StaffRole role) => switch (role) {
  StaffRole.employee => 'موظف',
  StaffRole.assistant => 'معاون',
};

/// Creates an account, or edits [member]. Closes with true once saved.
class StaffFormDialog extends StatefulWidget {
  const StaffFormDialog.create({super.key, required this.onCreate})
    : member = null,
      onSave = null;

  const StaffFormDialog.edit({
    super.key,
    required StaffMember this.member,
    required this.onSave,
  }) : onCreate = null;

  final StaffMember? member;
  final Future<void> Function(NewStaff staff)? onCreate;
  final Future<void> Function(StaffDetails details)? onSave;

  @override
  State<StaffFormDialog> createState() => _StaffFormDialogState();
}

class _StaffFormDialogState extends State<StaffFormDialog>
    with FormSubmission<StaffFormDialog> {
  late final _form = FormGroup({
    'name': FormControl<String>(
      value: widget.member?.name,
      validators: [Validators.required],
    ),
    'phone': FormControl<String>(value: widget.member?.phone),
    if (widget.member case final member?)
      'isActive': FormControl<bool>(value: member.isActive)
    else ...{
      'role': FormControl<StaffRole>(value: StaffRole.employee),
      'email': FormControl<String>(
        validators: [Validators.required, Validators.email],
      ),
      'password': FormControl<String>(
        validators: [
          Validators.required,
          Validators.minLength(NewStaff.minPasswordLength),
        ],
      ),
    },
  });

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  @override
  String describeFailure(Object error) => switch (error) {
    StaffRefusedException(:final refusal) => switch (refusal) {
      StaffRefusal.notAllowed => 'لا يملك حسابك صلاحية تنفيذ هذا التغيير',
      StaffRefusal.emailTaken => 'يوجد حساب آخر بهذا البريد الإلكتروني',
      StaffRefusal.weakPassword => 'كلمة المرور ضعيفة، اختر كلمة أقوى',
      StaffRefusal.invalidDetails => 'تحقق من الاسم والبريد الإلكتروني',
      StaffRefusal.serviceMissing =>
        'خدمة إنشاء الحسابات غير مفعّلة على الخادم بعد',
    },
    _ => 'تعذّر حفظ الحساب، يرجى المحاولة مجدداً',
  };

  T _value<T>(String name) => _form.control(name).value as T;

  Future<void> _submit() async {
    if (_form.invalid) {
      _form.markAllAsTouched();
      return;
    }
    final name = _value<String>('name');
    final phone = _value<String?>('phone');
    final isSaved = await submit(
      () => widget.member == null
          ? widget.onCreate!(
              NewStaff(
                name: name,
                phone: phone,
                role: _value('role'),
                email: _value('email'),
                password: _value('password'),
              ),
            )
          : widget.onSave!(
              StaffDetails(
                name: name,
                phone: phone,
                isActive: _value('isActive'),
              ),
            ),
    );
    if (isSaved && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    return ReactiveForm(
      formGroup: _form,
      child: BoraqDialog(
        title: member == null
            ? 'إنشاء حساب جديد'
            : 'تعديل حساب ${staffRoleLabel(member.role)}',
        onClose: isBusy ? null : () => Navigator.pop(context),
        children: [
          BoraqFieldGrid(
            fields: [
              BoraqLabelled(
                label: 'الاسم الكامل',
                child: BoraqTextField<String>(
                  key: const ValueKey('staff-name'),
                  formControlName: 'name',
                ),
              ),
              BoraqLabelled(
                label: 'رقم الهاتف (اختياري)',
                child: BoraqTextField<String>(
                  key: const ValueKey('staff-phone'),
                  formControlName: 'phone',
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                ),
              ),
            ],
          ),
          if (member == null) ...[
            BoraqDropdownField<StaffRole>(
              key: const ValueKey('staff-role'),
              formControlName: 'role',
              label: 'الدور',
              options: StaffRole.values,
              labelOf: (role) => switch (role) {
                StaffRole.employee => 'موظف: يعمل على لوحة التحكم',
                StaffRole.assistant => 'معاون: يرافق الرحلات ويؤكد الصعود',
              },
            ),
            BoraqFieldGrid(
              fields: [
                BoraqLabelled(
                  label: 'البريد الإلكتروني',
                  child: BoraqTextField<String>(
                    key: const ValueKey('staff-email'),
                    formControlName: 'email',
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    validationMessages: {
                      ValidationMessage.email: (_) =>
                          'أدخل بريداً إلكترونياً صحيحاً',
                    },
                  ),
                ),
                BoraqLabelled(
                  label: 'كلمة المرور الأولى',
                  child: BoraqTextField<String>(
                    key: const ValueKey('staff-password'),
                    formControlName: 'password',
                    textDirection: TextDirection.ltr,
                    autofillHints: const [AutofillHints.newPassword],
                    validationMessages: {
                      ValidationMessage.minLength: (_) =>
                          'استخدم 8 أحرف على الأقل',
                    },
                  ),
                ),
              ],
            ),
            Text(
              'سلّم البريد وكلمة المرور إلى صاحب الحساب ليسجّل الدخول بهما.',
              style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
            ),
          ] else
            const BoraqSwitchField(
              key: ValueKey('staff-active'),
              formControlName: 'isActive',
              label: 'الحساب نشط',
              note:
                  'يفقد الحساب المتوقف الوصول إلى بيانات الشركة فوراً. تبقى '
                  'الرحلات المسندة إلى المعاون كما هي.',
            ),
          BoraqFormActions(
            submitKey: const ValueKey('submit-staff'),
            submitLabel: member == null ? 'إنشاء الحساب' : 'حفظ التعديلات',
            isBusy: isBusy,
            failure: failure,
            onSubmit: _submit,
          ),
        ],
      ),
    );
  }
}
