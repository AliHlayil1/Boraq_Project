import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../core/forms/boraq_text_field.dart';
import '../../../core/theme/boraq_theme.dart';
import '../../../core/widgets/boraq_card.dart';
import '../../../core/widgets/boraq_form_fields.dart';
import '../../../core/widgets/boraq_logo_mark.dart';
import '../domain/repositories/auth_repository.dart';
import 'auth_controller.dart';

String _failureMessage(SignInFailure failure) => switch (failure) {
  SignInFailure.wrongCredentials =>
    'البريد الإلكتروني أو كلمة المرور غير صحيحة',
  SignInFailure.emailNotConfirmed => 'لم يتم تأكيد البريد الإلكتروني بعد',
  SignInFailure.tooManyAttempts => 'محاولات كثيرة، يرجى الانتظار ثم المحاولة',
  SignInFailure.notDashboardUser => 'هذا الحساب غير مخصص للوحة إدارة الشركات',
  SignInFailure.accountInactive => 'هذا الحساب متوقف، راجع إدارة شركتك',
  SignInFailure.companyInactive => 'حساب الشركة متوقف، راجع إدارة منصة بُراق',
  SignInFailure.unavailable =>
    'تعذّر الاتصال بالخادم، تحقق من الإنترنت وحاول مجدداً',
};

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _form = FormGroup({
    'email': FormControl<String>(validators: [Validators.required]),
    'password': FormControl<String>(validators: [Validators.required]),
  });
  var _isPasswordVisible = false;

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  void _submit() {
    final auth = ref.read(authControllerProvider);
    if (auth.status == AuthStatus.signingIn) return;
    if (_form.invalid) {
      _form.markAllAsTouched();
      return;
    }
    ref
        .read(authControllerProvider.notifier)
        .signIn(
          email: (_form.control('email').value as String).trim(),
          password: _form.control('password').value as String,
        );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final isBusy = auth.status == AuthStatus.signingIn;
    final failure = auth.failure;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(BoraqSpacing.md),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: BoraqCard(
              child: ReactiveForm(
                formGroup: _form,
                child: AutofillGroup(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: BoraqSpacing.md,
                    children: [
                      const Center(child: BoraqLogoMark()),
                      const _Heading(),
                      BoraqLabelled(
                        label: 'البريد الإلكتروني',
                        child: BoraqTextField<String>(
                          key: const ValueKey('sign-in-email'),
                          formControlName: 'email',
                          // Left to right, as in every mail address.
                          textDirection: TextDirection.ltr,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.username],
                        ),
                      ),
                      BoraqLabelled(
                        label: 'كلمة المرور',
                        child: BoraqTextField<String>(
                          key: const ValueKey('sign-in-password'),
                          formControlName: 'password',
                          textDirection: TextDirection.ltr,
                          keyboardType: TextInputType.visiblePassword,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          isObscured: !_isPasswordVisible,
                          onSubmitted: _submit,
                          suffixIcon: IconButton(
                            tooltip: _isPasswordVisible
                                ? 'إخفاء كلمة المرور'
                                : 'إظهار كلمة المرور',
                            onPressed: () => setState(
                              () => _isPasswordVisible = !_isPasswordVisible,
                            ),
                            icon: Icon(
                              _isPasswordVisible
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                      if (failure != null)
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            _failureMessage(failure),
                            style: BoraqText.bodySm.on(BoraqColors.error),
                          ),
                        ),
                      FilledButton(
                        key: const ValueKey('sign-in-submit'),
                        onPressed: isBusy ? null : _submit,
                        child: Text(
                          isBusy ? 'جاري تسجيل الدخول...' : 'تسجيل الدخول',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Semantics(
          header: true,
          child: Text(
            'تسجيل الدخول إلى بُراق',
            textAlign: TextAlign.center,
            style: BoraqText.headlineMd.on(BoraqColors.onSurface),
          ),
        ),
        Text(
          'لوحة إدارة شركات النقل بين المحافظات',
          textAlign: TextAlign.center,
          style: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
        ),
      ],
    );
  }
}
