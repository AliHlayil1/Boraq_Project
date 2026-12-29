import 'package:material_ui/material_ui.dart';

import '../navigation/admin_destination.dart';
import '../session/admin_notification.dart';
import '../session/admin_session.dart';
import '../theme/boraq_theme.dart';
import 'boraq_sidebar.dart';
import 'boraq_top_bar.dart';

/// Frame shared by every company admin screen: sidebar (a drawer below
/// [desktopBreakpoint]) and top bar around a [BoraqPage].
class BoraqAdminShell extends StatelessWidget {
  const BoraqAdminShell({
    super.key,
    required this.session,
    required this.notifications,
    required this.destination,
    required this.onNavigate,
    required this.onSignOut,
    required this.onSearch,
    required this.child,
  });

  static const desktopBreakpoint = 1024.0;

  final AdminSession session;

  /// Newest first; empty until they are loaded.
  final List<AdminNotification> notifications;
  final AdminDestination destination;
  final ValueChanged<AdminDestination> onNavigate;
  final VoidCallback onSignOut;
  final ValueChanged<String> onSearch;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= desktopBreakpoint;
    final unread = notifications.where((it) => !it.isRead).toList();
    final sidebar = BoraqSidebar(
      session: session,
      entries: [
        for (final item in AdminDestination.values.where(session.canOpen))
          BoraqSidebarEntry(
            icon: item.icon,
            label: item.label,
            isSelected: item == destination,
            badgeCount: item == AdminDestination.notifications
                ? unread.length
                : 0,
            onTap: () => onNavigate(item),
          ),
      ],
      onSignOut: onSignOut,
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
                BoraqTopBar(
                  session: session,
                  unread: unread,
                  destination: destination,
                  showMenuButton: !isDesktop,
                  onNavigate: onNavigate,
                  onSignOut: onSignOut,
                  onSearch: onSearch,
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

/// The scrolling content of an admin screen.
class BoraqPage extends StatelessWidget {
  const BoraqPage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDesktop =
        MediaQuery.sizeOf(context).width >= BoraqAdminShell.desktopBreakpoint;
    return SingleChildScrollView(
      padding: EdgeInsets.all(isDesktop ? BoraqSpacing.lg : BoraqSpacing.md),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1392),
          child: child,
        ),
      ),
    );
  }
}
