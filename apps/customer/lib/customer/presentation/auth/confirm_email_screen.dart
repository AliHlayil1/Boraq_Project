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

/// Takes the code that confirms a new account. The address can be entered too,
/// for people who come back later.
class ConfirmEmailScreen extends ConsumerStatefulWidget {
  const ConfirmEmailScreen({super.key, required this.email});

  final String? email;

  @override
  ConsumerState<ConfirmEmailScreen> createState() => _ConfirmEmailScreenState();
}

class _ConfirmEmailScreenState extends ConsumerState<ConfirmEmailScreen>
    with FormSubmission<ConfirmEmailScreen> {
  late final _form = FormGroup({
    'email': AccountFields.email(widget.email),
    'code': AccountFields.code(),
  });

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  @override
  String describeFailure(Object error) => describeAccountFailure(error);

  String get _email => (_form.control('email').value as String).trim();

  Future<void> _submit() async {
    if (_form.invalid) {
      _form.markAllAsTouched();
      return;
    }
    final isSaved = await submit(
      () => ref
          .read(customerAccountsProvider)
          .confirmEmail(
            email: _email,
            code: (_form.control('code').value as String).trim(),
          ),
    );
    if (!isSaved) return;
    await ref.read(authControllerProvider.notifier).adoptSession();
    if (!mounted) return;
    if (ref.read(sessionProvider) != null) {
      finishSignIn(context);
    } else {
      showBoraqNotice(context, 'تم تأكيد بريدك، سجّل الدخول للمتابعة');
    }
  }

  Future<void> _resend() async {
    final email = _form.control('email');
    if (email.invalid) {
      email.markAsTouched();
      return;
    }
    final isSent = await submit(
      () => ref.read(customerAccountsProvider).resendConfirmation(_email),
    );
    if (isSent && mounted) showBoraqNotice(context, 'أُرسل رمز جديد إلى بريدك');
  }

  @override
  Widget build(BuildContext context) {
    return AccountPage(
      title: 'تأكيد البريد الإلكتروني',
      message:
          'أدخل الرمز الذي أرسلناه إلى بريدك. إن لم تجده فتحقق من مجلد الرسائل '
          'غير المرغوبة.',
      form: _form,
      children: [
        AccountFields.emailField(),
        AccountFields.codeField(),
        AccountSubmit(
          buttonKey: const ValueKey('submit-code'),
          label: 'تأكيد الحساب',
          isBusy: isBusy,
          failure: failure,
          onPressed: _submit,
        ),
        TextButton(
          key: const ValueKey('resend-code'),
          onPressed: isBusy ? null : _resend,
          child: const Text('إرسال رمز جديد'),
        ),
      ],
    );
  }
}
