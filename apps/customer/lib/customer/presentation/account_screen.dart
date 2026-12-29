import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/forms/boraq_text_field.dart';
import 'package:boraq_shared/core/forms/form_submission.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_avatar.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_form_fields.dart';
import 'package:boraq_shared/core/widgets/boraq_mobile_page.dart';
import 'package:boraq_shared/core/widgets/boraq_notice.dart';
import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';

import 'customer_router.dart';
import 'widgets/sign_in_prompt.dart';
import 'widgets/unavailable_feature.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session == null) {
      return const BoraqMobilePage(
        title: 'حسابي',
        children: [
          SignInPrompt(
            icon: Icons.person_outline,
            message: 'سجّل دخولك لإدارة بياناتك وحجوزاتك.',
          ),
        ],
      );
    }
    return BoraqMobilePage(
      title: 'حسابي',
      children: [
        BoraqCard(
          padding: const EdgeInsets.all(BoraqSpacing.md),
          child: Row(
            spacing: BoraqSpacing.md,
            children: [
              BoraqAvatar(initials: session.userInitials, size: 64),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.userName,
                      style: BoraqText.titleLg.on(BoraqColors.onSurface),
                    ),
                    if (session.userEmail case final email?)
                      Text(
                        BoraqFormat.ltr(email),
                        style: BoraqText.bodyMd.on(
                          BoraqColors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const _ProfileForm(),
        BoraqCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _Link(
                key: const ValueKey('open-bookings'),
                icon: Icons.receipt_long_outlined,
                label: 'سجل حجوزاتي',
                onTap: () => context.go(CustomerPaths.bookings),
              ),
              const Divider(),
              _Link(
                key: const ValueKey('change-password'),
                icon: Icons.lock_reset_outlined,
                label: 'تغيير كلمة المرور',
                onTap: () => context.push(CustomerPaths.password),
              ),
            ],
          ),
        ),
        OutlinedButton.icon(
          key: const ValueKey('sign-out'),
          onPressed: ref.read(authControllerProvider.notifier).signOut,
          style: OutlinedButton.styleFrom(
            foregroundColor: BoraqColors.error,
            backgroundColor: BoraqColors.errorContainer,
            side: const BorderSide(color: BoraqColors.error),
          ),
          icon: const Icon(Icons.logout, size: 20),
          label: const Text('تسجيل الخروج'),
        ),
      ],
    );
  }
}

/// The customer's own name and phone. Only built while signed in.
class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm();

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm>
    with FormSubmission<_ProfileForm> {
  late final FormGroup _form;

  @override
  void initState() {
    super.initState();
    final session = ref.read(sessionProvider)!;
    _form = FormGroup({
      'name': FormControl<String>(
        value: session.userName,
        validators: [Validators.required],
      ),
      'phone': FormControl<String>(value: session.userPhone),
    });
  }

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  @override
  String describeFailure(Object error) =>
      'تعذّر حفظ بياناتك، يرجى المحاولة مجدداً';

  Future<void> _submit() async {
    if (_form.invalid) {
      _form.markAllAsTouched();
      return;
    }
    final isSaved = await submit(
      () => ref
          .read(authControllerProvider.notifier)
          .updateProfile(
            name: _form.control('name').value as String,
            phone: _form.control('phone').value as String?,
          ),
    );
    if (isSaved && mounted) showBoraqNotice(context, 'تم حفظ بياناتك');
  }

  @override
  Widget build(BuildContext context) {
    final email = ref.watch(sessionProvider)?.userEmail;
    return ReactiveForm(
      formGroup: _form,
      child: BoraqCard(
        padding: const EdgeInsets.all(BoraqSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: BoraqSpacing.md,
          children: [
            const BoraqSectionTitle(title: 'معلومات الحساب'),
            BoraqLabelled(
              label: 'الاسم الكامل',
              child: BoraqTextField<String>(
                key: const ValueKey('profile-name'),
                formControlName: 'name',
              ),
            ),
            BoraqLabelled(
              label: 'رقم الهاتف (اختياري)',
              child: BoraqTextField<String>(
                key: const ValueKey('profile-phone'),
                formControlName: 'phone',
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
              ),
            ),
            BoraqLabelled(
              label: 'البريد الإلكتروني',
              child: Text(
                email == null ? '—' : BoraqFormat.ltr(email),
                style: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
              ),
            ),
            const UnavailableNote(UnavailableFeature.emailChange),
            if (failure case final failure?)
              Text(failure, style: BoraqText.bodySm.on(BoraqColors.error)),
            FilledButton(
              key: const ValueKey('save-profile'),
              onPressed: isBusy ? null : _submit,
              child: const Text('حفظ التعديلات'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(BoraqSpacing.md),
          child: Row(
            spacing: 12,
            children: [
              Icon(icon, size: 20, color: BoraqColors.onSurfaceVariant),
              Expanded(
                child: Text(
                  label,
                  style: BoraqText.bodyMd.on(BoraqColors.onSurface),
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: BoraqColors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
