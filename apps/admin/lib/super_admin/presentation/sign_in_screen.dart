import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_admin_shell.dart';
import 'package:boraq_shared/core/widgets/boraq_badge.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_logo_mark.dart';
import 'package:boraq_shared/features/auth/presentation/sign_in_form.dart';

/// The brand beside the form, or above it on narrow windows.
class SuperAdminSignInScreen extends StatelessWidget {
  const SuperAdminSignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDesktop =
        MediaQuery.sizeOf(context).width >= BoraqAdminShell.desktopBreakpoint;
    const form = Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(BoraqSpacing.md),
        child: _FormCard(),
      ),
    );
    return Scaffold(
      body: isDesktop
          ? const Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 2, child: _BrandPanel(isDesktop: true)),
                Expanded(flex: 3, child: form),
              ],
            )
          : const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _BrandPanel(isDesktop: false),
                Expanded(child: form),
              ],
            ),
    );
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard();

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: const BoraqCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: BoraqSpacing.md,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: BoraqBadge(
                label: 'دخول المشرف العام',
                tone: BoraqTone.info,
                icon: Icons.admin_panel_settings_outlined,
                verticalPadding: 4,
              ),
            ),
            BoraqSectionTitle(
              title: 'تسجيل الدخول إلى إدارة المنصة',
              subtitle: 'أدخل بيانات حساب المشرف العام للمتابعة',
            ),
            SignInForm(
              wrongApplicationMessage: 'هذا الحساب ليس حساب المشرف العام',
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel({required this.isDesktop});

  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    final muted = BoraqColors.onPrimary.withValues(alpha: .8);
    return ColoredBox(
      color: BoraqColors.primary,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.all(isDesktop ? 48 : BoraqSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                spacing: 12,
                children: [
                  const BoraqLogoMark(),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'بُراق | BORAQ',
                          style: BoraqText.headlineLg.on(BoraqColors.onPrimary),
                        ),
                        Text(
                          'الإدارة العليا للمنصة',
                          style: BoraqText.bodySm.on(
                            BoraqColors.accentContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (isDesktop) ...[
                const Spacer(),
                Text(
                  'إدارة مركزية لشركات النقل بين المحافظات',
                  style: BoraqText.displayMd.on(BoraqColors.onPrimary),
                ),
                const SizedBox(height: BoraqSpacing.md),
                Text(
                  'أضف الشركات ومدراءها، وتابع نشاطها، وأوقفها أو أعد تفعيلها '
                  'من مكان واحد.',
                  style: BoraqText.bodyMd.on(muted),
                ),
                const Spacer(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
