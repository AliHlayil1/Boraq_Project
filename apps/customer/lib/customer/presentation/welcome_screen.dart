import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_logo_mark.dart';

import 'customer_providers.dart';
import 'customer_router.dart';

/// While the saved session is checked.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BoraqColors.primary,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: BoraqSpacing.md,
            children: [
              const BoraqLogoMark(size: 80),
              Text(
                'بُراق | BORAQ',
                style: BoraqText.headlineLg.on(BoraqColors.onPrimary),
              ),
              Text(
                'رحلاتك بين المحافظات، بسهولة وأمان',
                textAlign: TextAlign.center,
                style: BoraqText.bodyMd.on(BoraqColors.accentContainer),
              ),
              const SizedBox(height: BoraqSpacing.lg),
              const SizedBox.square(
                dimension: 28,
                child: CircularProgressIndicator(
                  color: BoraqColors.accentContainer,
                  strokeWidth: 3,
                  semanticsLabel: 'جاري التحميل',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown on the first launch only.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  Future<void> _start(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(welcomeMemoryProvider).markSeen();
    } catch (error) {
      // It is then shown once more.
      debugPrint('Remembering the welcome page failed: $error');
    }
    if (context.mounted) context.go(CustomerPaths.home);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: BoraqColors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(BoraqSpacing.lg),
          child: Column(
            children: [
              Row(
                spacing: 12,
                children: [
                  const BoraqLogoMark(),
                  Text(
                    'بُراق',
                    style: BoraqText.titleLg.on(BoraqColors.primary),
                  ),
                ],
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      spacing: BoraqSpacing.md,
                      children: [
                        Container(
                          width: 160,
                          height: 160,
                          decoration: const BoxDecoration(
                            color: BoraqColors.primaryContainer,
                            borderRadius: BorderRadius.all(Radius.circular(20)),
                          ),
                          child: const Icon(
                            Icons.explore_outlined,
                            size: 72,
                            color: BoraqColors.primary,
                          ),
                        ),
                        const SizedBox(height: BoraqSpacing.sm),
                        Text(
                          'اكتشف الرحلات المتاحة',
                          textAlign: TextAlign.center,
                          style: BoraqText.headlineLg.on(BoraqColors.onSurface),
                        ),
                        Text(
                          'ابحث وقارن بين رحلات شركات النقل بين المحافظات '
                          'السورية في مكان واحد وبأسعار واضحة.',
                          textAlign: TextAlign.center,
                          style: BoraqText.bodyMd.on(
                            BoraqColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey('start'),
                  onPressed: () => _start(context, ref),
                  child: const Text('ابدأ الآن'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
