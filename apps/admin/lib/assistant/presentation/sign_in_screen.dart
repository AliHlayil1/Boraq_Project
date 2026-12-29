import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_badge.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_logo_mark.dart';
import 'package:boraq_shared/features/auth/presentation/sign_in_form.dart';

class AssistantSignInScreen extends StatelessWidget {
  const AssistantSignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _BrandHeader(),
            Padding(
              padding: const EdgeInsets.all(BoraqSpacing.md),
              child: SafeArea(
                top: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: BoraqSpacing.md,
                  children: [
                    const BoraqCard(
                      padding: EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: BoraqSpacing.md,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: BoraqSpacing.sm,
                            children: [
                              Expanded(
                                child: BoraqSectionTitle(
                                  title: 'تسجيل الدخول',
                                  subtitle:
                                      'أدخل بيانات حسابك للوصول إلى رحلاتك',
                                ),
                              ),
                              BoraqBadge(
                                label: 'مساعد السائق',
                                tone: BoraqTone.info,
                              ),
                            ],
                          ),
                          SignInForm(
                            wrongApplicationMessage:
                                'هذا الحساب ليس حساب مساعد سائق',
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(BoraqSpacing.md),
                      decoration: BoxDecoration(
                        color: BoraqColors.primaryContainer,
                        borderRadius: BoraqRadius.card,
                        border: Border.all(color: BoraqColors.outlineVariant),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: BoraqSpacing.sm,
                        children: [
                          const Icon(
                            Icons.info_outline,
                            size: 20,
                            color: BoraqColors.primary,
                          ),
                          Expanded(
                            child: Text(
                              'هذا التطبيق مخصص لمساعدي السائقين فقط، وتنشئ '
                              'إدارة شركتك الحسابات وتديرها.',
                              style: BoraqText.bodySm.on(BoraqColors.primary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: BoraqColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: BoraqSpacing.md,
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
                          'تطبيق مساعد السائق',
                          style: BoraqText.bodySm.on(
                            BoraqColors.accentContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Text(
                'سجّل الدخول لمتابعة الرحلات المسندة إليك، وتأكيد صعود الركاب، '
                'وبدء الرحلة وإنهائها.',
                style: BoraqText.bodyMd.on(BoraqColors.onPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
