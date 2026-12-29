import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_avatar.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_mobile_page.dart';
import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';

import 'assistant_router.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    // For the moment between signing out and leaving this page.
    if (session == null) return const SizedBox.shrink();
    final muted = BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant);
    return BoraqMobilePage(
      title: 'الملف الشخصي',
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
                      Text(BoraqFormat.ltr(email), style: muted),
                    if (session.userPhone case final phone?)
                      Text(BoraqFormat.ltr(phone), style: muted),
                  ],
                ),
              ),
            ],
          ),
        ),
        BoraqCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _Line(
                icon: Icons.business_outlined,
                label: 'الشركة المشغلة',
                value: session.companyName,
              ),
              const Divider(),
              _Line(
                icon: Icons.badge_outlined,
                label: 'الدور الوظيفي',
                value: session.role.label,
              ),
            ],
          ),
        ),
        BoraqCard(
          padding: EdgeInsets.zero,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              key: const ValueKey('change-password'),
              borderRadius: BoraqRadius.card,
              onTap: () => context.push(AssistantPaths.password),
              child: const _Line(
                icon: Icons.lock_reset_outlined,
                label: 'تغيير كلمة المرور',
                trailing: Icon(
                  Icons.chevron_right,
                  color: BoraqColors.onSurfaceVariant,
                ),
              ),
            ),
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

class _Line extends StatelessWidget {
  const _Line({
    required this.icon,
    required this.label,
    this.value,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String? value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(BoraqSpacing.md),
      child: Row(
        spacing: 12,
        children: [
          Icon(icon, size: 20, color: BoraqColors.onSurfaceVariant),
          Text(label, style: BoraqText.bodyMd.on(BoraqColors.onSurface)),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child:
                  trailing ??
                  Text(
                    value ?? '',
                    textAlign: TextAlign.end,
                    style: BoraqText.labelLg.on(BoraqColors.onSurface),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
