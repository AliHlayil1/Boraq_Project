import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import 'package:boraq_shared/core/forms/form_submission.dart';
import 'package:boraq_shared/core/widgets/boraq_notice.dart';
import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';

import '../../data/customer_data_providers.dart';
import '../customer_router.dart';
import 'account_fields.dart';
import 'account_messages.dart';

enum _Step { email, code, password }

/// Replaces a forgotten password: the address, the emailed code, then the new
/// password. A code works once, so the password has a step of its own that can
/// be repeated.
class RecoverPasswordScreen extends ConsumerStatefulWidget {
  const RecoverPasswordScreen({super.key});

  @override
  ConsumerState<RecoverPasswordScreen> createState() =>
      _RecoverPasswordScreenState();
}

class _RecoverPasswordScreenState extends ConsumerState<RecoverPasswordScreen>
    with FormSubmission<RecoverPasswordScreen> {
  final _forms = {
    _Step.email: FormGroup({'email': AccountFields.email()}),
    _Step.code: FormGroup({'code': AccountFields.code()}),
    _Step.password: FormGroup(
      {
        'password': AccountFields.password(),
        'repeated': FormControl<String>(validators: [Validators.required]),
      },
      validators: [Validators.mustMatch('password', 'repeated')],
    ),
  };
  var _step = _Step.email;

  @override
  void dispose() {
    for (final form in _forms.values) {
      form.dispose();
    }
    super.dispose();
  }

  @override
  String describeFailure(Object error) => describeAccountFailure(error);

  String _value(_Step step, String name) =>
      (_forms[step]!.control(name).value as String).trim();

  Future<void> _submit() async {
    final form = _forms[_step]!;
    if (form.invalid) {
      form.markAllAsTouched();
      return;
    }
    final accounts = ref.read(customerAccountsProvider);
    final email = _value(_Step.email, 'email');
    final isDone = await submit(
      () => switch (_step) {
        _Step.email => accounts.sendRecoveryCode(email),
        _Step.code => accounts.verifyRecoveryCode(
          email: email,
          code: _value(_Step.code, 'code'),
        ),
        // As typed: spaces are part of a password.
        _Step.password => accounts.replacePassword(
          form.control('password').value as String,
        ),
      },
    );
    if (!isDone || !mounted) return;
    if (_step != _Step.password) {
      setState(() => _step = _Step.values[_step.index + 1]);
      return;
    }
    await ref.read(authControllerProvider.notifier).adoptSession();
    if (!mounted) return;
    showBoraqNotice(context, 'تم تغيير كلمة المرور');
    if (ref.read(sessionProvider) != null) finishSignIn(context);
  }

  @override
  Widget build(BuildContext context) {
    final (message, label) = switch (_step) {
      _Step.email => (
        'أدخل بريدك الإلكتروني لنرسل إليه رمزاً تختار به كلمة مرور جديدة.',
        'إرسال الرمز',
      ),
      _Step.code => (
        'إن كان لهذا البريد حساب فقد وصله رمز. أدخله هنا.',
        'متابعة',
      ),
      _Step.password => ('اختر كلمة المرور الجديدة.', 'حفظ كلمة المرور'),
    };
    return AccountPage(
      key: ValueKey(_step),
      title: 'استعادة كلمة المرور',
      message: message,
      form: _forms[_step]!,
      children: [
        ...switch (_step) {
          _Step.email => [AccountFields.emailField()],
          _Step.code => [AccountFields.codeField()],
          _Step.password => AccountFields.passwordFields(
            label: 'كلمة المرور الجديدة',
          ),
        },
        AccountSubmit(
          buttonKey: const ValueKey('submit-recover'),
          label: label,
          isBusy: isBusy,
          failure: failure,
          onPressed: _submit,
        ),
        if (_step == _Step.code)
          TextButton(
            key: const ValueKey('back-to-email'),
            onPressed: isBusy
                ? null
                : () => setState(() => _step = _Step.email),
            child: const Text('لم يصل الرمز؟ أرسله من جديد'),
          ),
      ],
    );
  }
}
