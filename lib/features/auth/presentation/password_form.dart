import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../core/forms/boraq_text_field.dart';
import '../../../core/forms/form_submission.dart';
import '../../../core/theme/boraq_theme.dart';
import '../../../core/widgets/boraq_form_fields.dart';
import '../../../core/widgets/boraq_notice.dart';
import '../../../core/widgets/boraq_save_row.dart';
import '../data/auth_repository_provider.dart';
import '../domain/repositories/auth_repository.dart';

/// Changes the user's own password.
class PasswordForm extends ConsumerStatefulWidget {
  const PasswordForm({super.key});

  @override
  ConsumerState<PasswordForm> createState() => _PasswordFormState();
}

class _PasswordFormState extends ConsumerState<PasswordForm>
    with FormSubmission<PasswordForm> {
  static const _minLength = 8;

  final _form = FormGroup(
    {
      'current': FormControl<String>(validators: [Validators.required]),
      'new': FormControl<String>(
        validators: [Validators.required, Validators.minLength(_minLength)],
      ),
      'repeated': FormControl<String>(validators: [Validators.required]),
    },
    validators: [Validators.mustMatch('new', 'repeated')],
  );

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  @override
  String describeFailure(Object error) => switch (error) {
    PasswordChangeException(:final failure) => switch (failure) {
      PasswordChangeFailure.wrongCurrentPassword =>
        'كلمة المرور الحالية غير صحيحة',
      PasswordChangeFailure.weakPassword => 'كلمة المرور ضعيفة، اختر كلمة أقوى',
      PasswordChangeFailure.samePassword =>
        'كلمة المرور الجديدة مطابقة للحالية',
    },
    _ => 'تعذّر تغيير كلمة المرور، يرجى المحاولة مجدداً',
  };

  Future<void> _submit() async {
    if (_form.invalid) {
      _form.markAllAsTouched();
      return;
    }
    final isSaved = await submit(
      () => ref
          .read(authRepositoryProvider)
          .changePassword(
            currentPassword: _form.control('current').value as String,
            newPassword: _form.control('new').value as String,
          ),
    );
    if (!isSaved || !mounted) return;
    _form.reset();
    showBoraqNotice(context, 'تم تغيير كلمة المرور');
  }

  BoraqLabelled _field(String name, String label, String autofillHint) =>
      BoraqLabelled(
        label: label,
        child: BoraqTextField<String>(
          key: ValueKey('password-$name'),
          formControlName: name,
          isObscured: true,
          textDirection: TextDirection.ltr,
          autofillHints: [autofillHint],
          validationMessages: {
            ValidationMessage.minLength: (_) =>
                'استخدم $_minLength أحرف على الأقل',
            ValidationMessage.mustMatch: (_) => 'كلمتا المرور غير متطابقتين',
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ReactiveForm(
      formGroup: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: BoraqSpacing.md,
        children: [
          _field('current', 'كلمة المرور الحالية', AutofillHints.password),
          BoraqFieldGrid(
            fields: [
              _field('new', 'كلمة المرور الجديدة', AutofillHints.newPassword),
              _field(
                'repeated',
                'تكرار كلمة المرور الجديدة',
                AutofillHints.newPassword,
              ),
            ],
          ),
          BoraqSaveRow(
            buttonKey: const ValueKey('save-password'),
            label: 'تغيير كلمة المرور',
            failure: failure,
            onPressed: isBusy ? null : _submit,
          ),
        ],
      ),
    );
  }
}
