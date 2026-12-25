import 'package:material_ui/material_ui.dart';

import '../../../core/theme/boraq_theme.dart';
import '../../../core/widgets/boraq_card.dart';
import '../../../core/widgets/boraq_logo_mark.dart';
import '../domain/repositories/auth_repository.dart';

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

class SignInScreen extends StatefulWidget {
  const SignInScreen({
    super.key,
    required this.isBusy,
    required this.failure,
    required this.onSubmit,
  });

  final bool isBusy;

  /// Why the last attempt was refused, if it was.
  final SignInFailure? failure;
  final void Function(String email, String password) onSubmit;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  static const _required = 'هذا الحقل مطلوب';

  final _email = TextEditingController();
  final _password = TextEditingController();
  var _isPasswordVisible = false;
  var _showErrors = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.isBusy) return;
    final email = _email.text.trim();
    if (email.isEmpty || _password.text.isEmpty) {
      setState(() => _showErrors = true);
      return;
    }
    widget.onSubmit(email, _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final failure = widget.failure;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(BoraqSpacing.md),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: BoraqCard(
              child: AutofillGroup(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: BoraqSpacing.md,
                  children: [
                    const Center(child: BoraqLogoMark()),
                    Column(
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            'تسجيل الدخول إلى بُراق',
                            textAlign: TextAlign.center,
                            style: BoraqText.headlineMd.on(
                              BoraqColors.onSurface,
                            ),
                          ),
                        ),
                        Text(
                          'لوحة إدارة شركات النقل بين المحافظات',
                          textAlign: TextAlign.center,
                          style: BoraqText.bodyMd.on(
                            BoraqColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    _field(
                      key: 'sign-in-email',
                      label: 'البريد الإلكتروني',
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHint: AutofillHints.username,
                      action: TextInputAction.next,
                    ),
                    _field(
                      key: 'sign-in-password',
                      label: 'كلمة المرور',
                      controller: _password,
                      keyboardType: TextInputType.visiblePassword,
                      autofillHint: AutofillHints.password,
                      action: TextInputAction.done,
                      isObscured: !_isPasswordVisible,
                      suffix: IconButton(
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
                      onPressed: widget.isBusy ? null : _submit,
                      child: Text(
                        widget.isBusy ? 'جاري تسجيل الدخول...' : 'تسجيل الدخول',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field({
    required String key,
    required String label,
    required TextEditingController controller,
    required TextInputType keyboardType,
    required String autofillHint,
    required TextInputAction action,
    bool isObscured = false,
    Widget? suffix,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.xs,
      children: [
        Text(label, style: BoraqText.labelMd.on(BoraqColors.onSurface)),
        TextField(
          key: ValueKey(key),
          controller: controller,
          // Typed left to right, as in every mail address and password.
          textDirection: TextDirection.ltr,
          keyboardType: keyboardType,
          textInputAction: action,
          autofillHints: [autofillHint],
          autocorrect: false,
          enableSuggestions: false,
          obscureText: isObscured,
          onChanged: _showErrors ? (_) => setState(() {}) : null,
          onSubmitted: action == TextInputAction.done ? (_) => _submit() : null,
          style: BoraqText.bodyMd.on(BoraqColors.onSurface),
          decoration: InputDecoration(
            suffixIcon: suffix,
            errorText: _showErrors && controller.text.trim().isEmpty
                ? _required
                : null,
          ),
        ),
      ],
    );
  }
}
