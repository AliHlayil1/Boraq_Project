import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/session/admin_session.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/time/syria_time.dart';
import 'package:boraq_shared/core/widgets/boraq_admin_shell.dart';
import 'package:boraq_shared/core/widgets/boraq_sidebar.dart';
import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';

import 'super_admin_router.dart';

/// Sidebar (a drawer on narrow windows) and top bar around the open screen.
class SuperAdminShell extends ConsumerWidget {
  const SuperAdminShell({
    super.key,
    required this.destination,
    required this.child,
  });

  final PlatformDestination destination;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    // For the moment between signing out and leaving this page.
    if (session == null) return const SizedBox.shrink();
    final isDesktop =
        MediaQuery.sizeOf(context).width >= BoraqAdminShell.desktopBreakpoint;
    final sidebar = BoraqSidebar(
      session: session,
      tagline: 'الإدارة العليا للمنصة',
      showsCompany: false,
      entries: [
        for (final item in PlatformDestination.values)
          BoraqSidebarEntry(
            icon: item.icon,
            label: item.label,
            isSelected: item == destination,
            onTap: () => context.go(item.path),
          ),
      ],
      onSignOut: ref.read(authControllerProvider.notifier).signOut,
    );
    return Scaffold(
      drawer: isDesktop
          ? null
          : Drawer(
              width: BoraqSidebar.width,
              shape: const RoundedRectangleBorder(),
              child: sidebar,
            ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isDesktop) SizedBox(width: BoraqSidebar.width, child: sidebar),
          Expanded(
            child: Column(
              children: [
                _TopBar(
                  destination: destination,
                  session: session,
                  isDesktop: isDesktop,
                ),
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.destination,
    required this.session,
    required this.isDesktop,
  });

  final PlatformDestination destination;
  final AdminSession session;
  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? BoraqSpacing.lg : BoraqSpacing.md,
        vertical: 12,
      ),
      decoration: const BoxDecoration(
        color: BoraqColors.surface,
        border: Border(bottom: BorderSide(color: BoraqColors.outlineVariant)),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          spacing: BoraqSpacing.md,
          children: [
            if (!isDesktop)
              IconButton(
                tooltip: 'فتح القائمة',
                onPressed: Scaffold.of(context).openDrawer,
                icon: const Icon(Icons.menu, size: 20),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'إدارة المنصة  /  ${destination.label}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BoraqText.labelMd.on(BoraqColors.onSurfaceVariant),
                  ),
                  Semantics(
                    header: true,
                    child: Text(
                      destination.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: BoraqText.headlineMd.on(BoraqColors.onSurface),
                    ),
                  ),
                ],
              ),
            ),
            if (isDesktop)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: const BoxDecoration(
                  color: BoraqColors.surfaceContainer,
                  borderRadius: BoraqRadius.pill,
                ),
                child: Text(
                  BoraqFormat.longDate(SyriaTime.now()),
                  style: BoraqText.labelMd.on(BoraqColors.onSurfaceVariant),
                ),
              ),
            IconButton(
              tooltip: 'حساب ${session.userName}',
              onPressed: () => context.go(PlatformDestination.profile.path),
              icon: CircleAvatar(
                radius: 16,
                backgroundColor: BoraqColors.primary,
                child: Text(
                  session.userInitials,
                  style: BoraqText.labelMd.on(BoraqColors.onPrimary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
