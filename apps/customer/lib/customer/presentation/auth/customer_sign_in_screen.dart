import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_logo_mark.dart';
import 'package:boraq_shared/features/auth/domain/repositories/auth_repository.dart';
import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';
import 'package:boraq_shared/features/auth/presentation/sign_in_form.dart';

import '../customer_router.dart';

class CustomerSignInScreen extends ConsumerWidget {
  const CustomerSignInScreen({super.key});

  /// Those pages close with true once they opened a session.
  Future<void> _open(BuildContext context, String path) async {
    final isSignedIn = await context.push<bool>(path) ?? false;
    if (isSignedIn && context.mounted) finishSignIn(context);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(sessionProvider, (_, session) {
      // A page opened from here closes this one itself.
      if (session != null && (ModalRoute.of(context)?.isCurrent ?? false)) {
        finishSignIn(context);
      }
    });
    final isUnconfirmed = ref.watch(
      authControllerProvider.select(
        (auth) => auth.failure == SignInFailure.emailNotConfirmed,
      ),
    );
    return Scaffold(
      appBar: AppBar(
        backgroundColor: BoraqColors.background,
        shape: const Border(),
        actions: [
          TextButton(
            key: const ValueKey('browse-as-visitor'),
            onPressed: () => context.go(CustomerPaths.home),
            child: const Text('متابعة التصفح كزائر'),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(BoraqSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: BoraqSpacing.md,
            children: [
              const Center(child: BoraqLogoMark(size: 56)),
              Text(
                'تسجيل الدخول',
                textAlign: TextAlign.center,
                style: BoraqText.headlineLg.on(BoraqColors.onSurface),
              ),
              Text(
                'سجّل دخولك لإتمام الحجز وإدارة تذاكرك',
                textAlign: TextAlign.center,
                style: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
              ),
              BoraqCard(
                padding: const EdgeInsets.all(BoraqSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: BoraqSpacing.sm,
                  children: [
                    const SignInForm(
                      wrongApplicationMessage:
                          'هذا حساب موظف، استخدم التطبيق المخصص له',
                      accountInactiveMessage:
                          'هذا الحساب متوقف، راجع إدارة منصة بُراق',
                    ),
                    if (isUnconfirmed)
                      OutlinedButton(
                        key: const ValueKey('open-confirm'),
                        onPressed: () =>
                            _open(context, CustomerPaths.confirmEmail()),
                        child: const Text('إدخال رمز التأكيد'),
                      ),
                    TextButton(
                      key: const ValueKey('open-recover'),
                      onPressed: () => _open(context, CustomerPaths.recover),
                      child: const Text('نسيت كلمة المرور؟'),
                    ),
                  ],
                ),
              ),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'ليس لديك حساب؟',
                    style: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
                  ),
                  TextButton(
                    key: const ValueKey('open-register'),
                    onPressed: () => _open(context, CustomerPaths.register),
                    child: const Text('إنشاء حساب جديد'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
