import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../../core/forms/boraq_text_field.dart';
import '../../../../core/forms/form_submission.dart';
import '../../../../core/widgets/boraq_form_fields.dart';
import '../../../../core/widgets/boraq_notice.dart';
import '../../../../core/widgets/boraq_save_row.dart';
import '../../../auth/presentation/auth_controller.dart';
import 'settings_card.dart';

/// The user's own name and phone.
class ProfileCard extends ConsumerStatefulWidget {
  const ProfileCard({super.key});

  @override
  ConsumerState<ProfileCard> createState() => _ProfileCardState();
}

class _ProfileCardState extends ConsumerState<ProfileCard>
    with FormSubmission<ProfileCard> {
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
      child: SettingsCard(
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
