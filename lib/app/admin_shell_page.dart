import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/navigation/admin_destination.dart';
import '../core/navigation/open_destination.dart';
import '../core/navigation/search_query.dart';
import '../core/widgets/boraq_admin_shell.dart';
import '../features/auth/presentation/auth_controller.dart';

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
      destination: destination,
      onNavigate: (target) => openDestination(context, ref, target),
      onSignOut: ref.read(authControllerProvider.notifier).signOut,
      onSearch: (query) => ref.read(search.notifier).change(query),
      child: child,
    );
  }
}
