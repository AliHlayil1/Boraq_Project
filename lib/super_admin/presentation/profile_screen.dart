import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatting/boraq_formatters.dart';
import '../../core/theme/boraq_theme.dart';
import '../../core/widgets/boraq_admin_shell.dart';
import '../../core/widgets/boraq_card.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/password_form.dart';
import '../../features/settings/presentation/widgets/profile_card.dart';
import '../../features/settings/presentation/widgets/settings_card.dart';

class PlatformProfileScreen extends ConsumerWidget {
  const PlatformProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    // For the moment between signing out and leaving this page.
    if (session == null) return const SizedBox.shrink();
    return BoraqPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: BoraqSpacing.lg,
        children: [
          BoraqCard(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: BoraqSpacing.md,
              runSpacing: BoraqSpacing.md,
              children: [
                BoraqSectionTitle(
                  title: session.userName,
                  subtitle: [
                    session.role.label,
                    if (session.userEmail case final email?)
                      BoraqFormat.ltr(email),
                  ].join(' • '),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('sign-out'),
                  onPressed: ref.read(authControllerProvider.notifier).signOut,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: BoraqColors.error,
                    side: const BorderSide(color: BoraqColors.error),
                    minimumSize: const Size(0, 38),
                  ),
                  icon: const Icon(Icons.logout_outlined, size: 18),
                  label: const Text('إنهاء الجلسة'),
                ),
              ],
            ),
          ),
          const ProfileCard(),
          const SettingsCard(
            title: 'كلمة المرور',
            subtitle: 'استخدم كلمة مرور لا تستخدمها في مكان آخر.',
            children: [PasswordForm()],
          ),
        ],
      ),
    );
  }
}
