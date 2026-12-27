import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/formatting/boraq_formatters.dart';
import '../../../core/theme/boraq_theme.dart';
import '../../../core/widgets/boraq_admin_shell.dart';
import '../../../core/widgets/boraq_fact.dart';
import '../../../core/widgets/boraq_form_fields.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/password_form.dart';
import 'widgets/profile_card.dart';
import 'widgets/settings_card.dart';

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
          const ProfileCard(),
          const SettingsCard(
            title: 'كلمة المرور',
            subtitle: 'غيّرها إن كان شخص آخر قد أعدّها لك.',
            children: [PasswordForm()],
          ),
          SettingsCard(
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
