import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';

import '../customer_router.dart';

/// Shown to visitors in place of what needs an account.
class SignInPrompt extends ConsumerWidget {
  const SignInPrompt({super.key, required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BoraqCard(
      padding: const EdgeInsets.all(BoraqSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: BoraqSpacing.sm,
        children: [
          BoraqEmptyState(
            icon: icon,
            title: 'سجّل الدخول أولاً',
            message: message,
          ),
          FilledButton(
            key: const ValueKey('prompt-sign-in'),
            onPressed: () => ensureSignedIn(context, ref),
            child: const Text('تسجيل الدخول'),
          ),
          OutlinedButton(
            key: const ValueKey('prompt-register'),
            onPressed: () => context.push<bool>(CustomerPaths.register),
            child: const Text('إنشاء حساب جديد'),
          ),
        ],
      ),
    );
  }
}
