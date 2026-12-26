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
import '../../../core/widgets/boraq_save_row.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/password_form.dart';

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
          const _SettingsCard(
            title: 'كلمة المرور',
            subtitle: 'غيّرها إن كان شخص آخر قد أعدّها لك.',
            children: [PasswordForm()],
          ),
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
          BoraqSaveRow(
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
