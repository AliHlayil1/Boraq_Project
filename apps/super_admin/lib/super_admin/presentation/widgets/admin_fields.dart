import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import 'package:boraq_shared/core/forms/boraq_text_field.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_form_fields.dart';

import '../../domain/company.dart';

/// The fields of a new admin account, inside a form that has [controls].
class AdminFields extends StatelessWidget {
  const AdminFields({super.key});

  static Map<String, FormControl<String>> controls() => {
    'adminName': FormControl(validators: [Validators.required]),
    'adminPhone': FormControl(),
    'email': FormControl(validators: [Validators.required, Validators.email]),
    'password': FormControl(
      validators: [
        Validators.required,
        Validators.minLength(NewCompanyAdmin.minPasswordLength),
      ],
    ),
  };

  static NewCompanyAdmin read(FormGroup form) => NewCompanyAdmin(
    name: form.control('adminName').value as String,
    phone: form.control('adminPhone').value as String?,
    email: form.control('email').value as String,
    password: form.control('password').value as String,
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.md,
      children: [
        BoraqFieldGrid(
          fields: [
            BoraqLabelled(
              label: 'اسم المدير الكامل',
              child: BoraqTextField<String>(
                key: const ValueKey('admin-name'),
                formControlName: 'adminName',
              ),
            ),
            BoraqLabelled(
              label: 'هاتف المدير (اختياري)',
              child: BoraqTextField<String>(
                key: const ValueKey('admin-phone'),
                formControlName: 'adminPhone',
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
              ),
            ),
            BoraqLabelled(
              label: 'البريد الإلكتروني',
              child: BoraqTextField<String>(
                key: const ValueKey('admin-email'),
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
                key: const ValueKey('admin-password'),
                formControlName: 'password',
                textDirection: TextDirection.ltr,
                autofillHints: const [AutofillHints.newPassword],
                validationMessages: {
                  ValidationMessage.minLength: (_) =>
                      'استخدم ${NewCompanyAdmin.minPasswordLength} أحرف على '
                      'الأقل',
                },
              ),
            ),
          ],
        ),
        Text(
          'سلّم البريد وكلمة المرور إلى المدير ليسجّل الدخول بهما، ثم يغيّر '
          'كلمة المرور من الإعدادات.',
          style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
        ),
      ],
    );
  }
}
