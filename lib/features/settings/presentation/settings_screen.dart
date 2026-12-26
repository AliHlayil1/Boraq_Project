import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../core/forms/boraq_text_field.dart';
import '../../../core/forms/form_submission.dart';
import '../../../core/formatting/boraq_formatters.dart';
import '../../../core/theme/boraq_theme.dart';
import '../../../core/widgets/boraq_admin_shell.dart';
import '../../../core/widgets/boraq_card.dart';
import '../../../core/widgets/boraq_fact.dart';
import '../../../core/widgets/boraq_form_fields.dart';
import '../../../core/widgets/boraq_notice.dart';
import '../../auth/data/auth_repository_provider.dart';
import '../../auth/domain/repositories/auth_repository.dart';
import '../../auth/presentation/auth_controller.dart';

/// The user's own details and password. Company details belong to the platform
/// administration, so they are only shown.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    // For the moment between signing out and leaving this page.
    if (session == null) return const SizedBox.shrink();
    final style = BoraqText.bodyMd.on(BoraqColors.onSurface);
    return BoraqPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: BoraqSpacing.lg,
        children: [
          const _ProfileCard(),
          const _PasswordCard(),
          _SettingsCard(
            title: 'الشركة',
            subtitle: 'تعدّل إدارة منصة بُراق هذه البيانات.',
            children: [
              BoraqFieldGrid(
                fields: [
                  BoraqFact(
                    label: 'اسم الشركة',
                    value: session.companyName,
                    style: style,
                  ),
                  BoraqFact(
                    label: 'المدينة',
                    value: session.companyCity ?? 'غير مسجلة',
                    style: style,
                  ),
                  BoraqFact(
                    label: 'هاتف الشركة',
                    value: switch (session.companyPhone) {
                      null => 'غير مسجل',
                      final phone => BoraqFormat.ltr(phone),
                    },
                    style: style,
                  ),
                  BoraqFact(
                    label: 'دورك',
                    value: session.role.label,
                    style: style,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return BoraqCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: BoraqSpacing.md,
        children: [
          BoraqSectionTitle(title: title, subtitle: subtitle),
          const Divider(),
          ...children,
        ],
      ),
    );
  }
}

class _SaveRow extends StatelessWidget {
  const _SaveRow({
    required this.buttonKey,
    required this.label,
    required this.failure,
    required this.onPressed,
  });

  final Key buttonKey;
  final String label;
  final String? failure;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: BoraqSpacing.sm,
      children: [
        if (failure case final failure?)
          Text(failure, style: BoraqText.bodySm.on(BoraqColors.error)),
        FilledButton(key: buttonKey, onPressed: onPressed, child: Text(label)),
      ],
    );
  }
}

class _ProfileCard extends ConsumerStatefulWidget {
  const _ProfileCard();

  @override
  ConsumerState<_ProfileCard> createState() => _ProfileCardState();
}

class _ProfileCardState extends ConsumerState<_ProfileCard>
    with FormSubmission<_ProfileCard> {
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
    return ReactiveForm(
      formGroup: _form,
      child: _SettingsCard(
        title: 'بياناتي',
        subtitle: 'يظهر الاسم في لوحة التحكم.',
        children: [
          BoraqFieldGrid(
            fields: [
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
            ],
          ),
          _SaveRow(
            buttonKey: const ValueKey('save-profile'),
            label: 'حفظ بياناتي',
            failure: failure,
            onPressed: isBusy ? null : _submit,
          ),
        ],
      ),
    );
  }
}

class _PasswordCard extends ConsumerStatefulWidget {
  const _PasswordCard();

  @override
  ConsumerState<_PasswordCard> createState() => _PasswordCardState();
}

class _PasswordCardState extends ConsumerState<_PasswordCard>
    with FormSubmission<_PasswordCard> {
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
      child: _SettingsCard(
        title: 'كلمة المرور',
        subtitle: 'غيّرها إن كان شخص آخر قد أعدّها لك.',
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
          _SaveRow(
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
