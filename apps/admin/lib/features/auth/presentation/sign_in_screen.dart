import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_logo_mark.dart';
import 'package:boraq_shared/features/auth/presentation/sign_in_form.dart';

class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(BoraqSpacing.md),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: const BoraqCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: BoraqSpacing.md,
                children: [
                  Center(child: BoraqLogoMark()),
                  _Heading(),
                  SignInForm(
                    wrongApplicationMessage:
                        'هذا الحساب غير مخصص للوحة إدارة الشركات',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Semantics(
          header: true,
          child: Text(
            'تسجيل الدخول إلى بُراق',
            textAlign: TextAlign.center,
            style: BoraqText.headlineMd.on(BoraqColors.onSurface),
          ),
        ),
        Text(
          'لوحة إدارة شركات النقل بين المحافظات',
          textAlign: TextAlign.center,
          style: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
        ),
      ],
    );
  }
}
