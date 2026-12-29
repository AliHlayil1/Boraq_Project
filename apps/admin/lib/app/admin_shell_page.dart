import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/navigation/admin_destination.dart';
import 'package:boraq_shared/core/navigation/search_query.dart';
import 'package:boraq_shared/core/widgets/boraq_admin_shell.dart';
import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';
import 'package:boraq_shared/features/notifications/presentation/notifications_providers.dart';

/// Puts the signed-in user's shell around the open screen.
class AdminShellPage extends ConsumerWidget {
  const AdminShellPage({
    super.key,
    required this.destination,
    required this.child,
  });

  final AdminDestination destination;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    // For the moment between signing out and leaving this page.
    if (session == null) return const SizedBox.shrink();
    final search = searchQueryProvider(destination);
    // Keeps what was typed while the screen is still loading.
    ref.listen(search, (_, _) {});
    return BoraqAdminShell(
      session: session,
      // Failing to load them must not disturb the open screen.
      notifications: ref.watch(notificationsProvider).value ?? const [],
      destination: destination,
      onNavigate: (target) => context.go(target.path),
      onSignOut: ref.read(authControllerProvider.notifier).signOut,
      onSearch: (query) => ref.read(search.notifier).change(query),
      child: child,
    );
  }
}
