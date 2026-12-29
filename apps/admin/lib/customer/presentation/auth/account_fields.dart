import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import 'package:boraq_shared/core/forms/boraq_text_field.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_form_fields.dart';
import 'package:boraq_shared/core/widgets/boraq_mobile_page.dart';

/// The controls that registering and recovering an account share.
abstract final class AccountFields {
  static const _minPassword = 8;

  static FormControl<String> email([String? value]) => FormControl<String>(
    value: value,
    validators: [Validators.required, Validators.email],
  );

  static FormControl<String> code() => FormControl<String>(
    validators: [Validators.required, Validators.pattern(r'^\s*\d{6,10}\s*$')],
  );

  static FormControl<String> password() => FormControl<String>(
    validators: [Validators.required, Validators.minLength(_minPassword)],
  );

  static Widget emailField() => BoraqLabelled(
    label: 'البريد الإلكتروني',
    child: BoraqTextField<String>(
      key: const ValueKey('account-email'),
      formControlName: 'email',
      textDirection: TextDirection.ltr,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.email],
      validationMessages: {
        ValidationMessage.email: (_) => 'عنوان البريد الإلكتروني غير صالح',
      },
    ),
  );

  static Widget codeField() => BoraqLabelled(
    label: 'الرمز المرسل إلى بريدك',
    child: BoraqTextField<String>(
      key: const ValueKey('account-code'),
      formControlName: 'code',
      textDirection: TextDirection.ltr,
      keyboardType: TextInputType.number,
      maxLength: 10,
      autofillHints: const [AutofillHints.oneTimeCode],
      validationMessages: {
        ValidationMessage.pattern: (_) => 'أدخل الأرقام كما وصلتك في البريد',
      },
    ),
  );

  static List<Widget> passwordFields({String label = 'كلمة المرور'}) => [
    for (final (name, label) in [
      ('password', label),
      ('repeated', 'تأكيد كلمة المرور'),
    ])
      BoraqLabelled(
        label: label,
        child: BoraqTextField<String>(
          key: ValueKey('account-$name'),
          formControlName: name,
          isObscured: true,
          textDirection: TextDirection.ltr,
          hintText: name == 'password' ? '$_minPassword أحرف على الأقل' : null,
          autofillHints: const [AutofillHints.newPassword],
          validationMessages: {
            ValidationMessage.minLength: (_) =>
                'استخدم $_minPassword أحرف على الأقل',
            ValidationMessage.mustMatch: (_) => 'كلمتا المرور غير متطابقتين',
          },
        ),
      ),
  ];
}

/// Why the last attempt failed, above the button that submits.
class AccountSubmit extends StatelessWidget {
  const AccountSubmit({
    super.key,
    required this.buttonKey,
    required this.label,
    required this.isBusy,
    required this.failure,
    required this.onPressed,
  });

  final Key buttonKey;
  final String label;
  final bool isBusy;
  final String? failure;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.sm,
      children: [
        if (failure case final failure?)
          Semantics(
            liveRegion: true,
            child: Text(failure, style: BoraqText.bodySm.on(BoraqColors.error)),
          ),
        FilledButton(
          key: buttonKey,
          onPressed: isBusy ? null : onPressed,
          child: Text(isBusy ? 'جاري المتابعة...' : label),
        ),
      ],
    );
  }
}

/// A title and what to do, over the form of an account page.
class AccountPage extends StatelessWidget {
  const AccountPage({
    super.key,
    required this.title,
    required this.message,
    required this.form,
    required this.children,
  });

  final String title;
  final String message;
  final FormGroup form;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return BoraqMobilePage(
      title: title,
      children: [
        Text(message, style: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant)),
        ReactiveForm(
          formGroup: form,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: BoraqSpacing.md,
              children: children,
            ),
          ),
        ),
      ],
    );
  }
}
