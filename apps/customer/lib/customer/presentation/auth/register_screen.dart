import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import 'package:boraq_shared/core/forms/boraq_text_field.dart';
import 'package:boraq_shared/core/forms/form_submission.dart';
import 'package:boraq_shared/core/widgets/boraq_form_fields.dart';
import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';

import '../../data/customer_data_providers.dart';
import '../customer_router.dart';
import 'account_fields.dart';
import 'account_messages.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen>
    with FormSubmission<RegisterScreen> {
  final _form = FormGroup(
    {
      'name': FormControl<String>(validators: [Validators.required]),
      'email': AccountFields.email(),
      'password': AccountFields.password(),
      'repeated': FormControl<String>(validators: [Validators.required]),
    },
    validators: [Validators.mustMatch('password', 'repeated')],
  );

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  @override
  String describeFailure(Object error) => describeAccountFailure(error);

  Future<void> _submit() async {
    if (_form.invalid) {
      _form.markAllAsTouched();
      return;
    }
    final email = (_form.control('email').value as String).trim();
    var needsCode = true;
    final isSaved = await submit(() async {
      needsCode = await ref
          .read(customerAccountsProvider)
          .register(
            name: (_form.control('name').value as String).trim(),
            email: email,
            password: _form.control('password').value as String,
          );
    });
    if (!isSaved || !mounted) return;
    if (needsCode) {
      final isConfirmed = await context.push<bool>(
        CustomerPaths.confirmEmail(email),
      );
      if (isConfirmed != true) return;
    } else {
      await ref.read(authControllerProvider.notifier).adoptSession();
    }
    if (mounted && ref.read(sessionProvider) != null) finishSignIn(context);
  }

  @override
  Widget build(BuildContext context) {
    return AccountPage(
      title: 'إنشاء حساب جديد',
      message:
          'أنشئ حسابك بالبريد الإلكتروني لحجز تذاكرك بسهولة. نرسل إلى بريدك '
          'رمزاً لتأكيده.',
      form: _form,
      children: [
        BoraqLabelled(
          label: 'الاسم الكامل',
          child: BoraqTextField<String>(
            key: const ValueKey('account-name'),
            formControlName: 'name',
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
          ),
        ),
        AccountFields.emailField(),
        ...AccountFields.passwordFields(),
        AccountSubmit(
          buttonKey: const ValueKey('submit-register'),
          label: 'إنشاء الحساب',
          isBusy: isBusy,
          failure: failure,
          onPressed: _submit,
        ),
      ],
    );
  }
}
