import 'package:material_ui/material_ui.dart';

import '../formatting/boraq_formatters.dart';
import '../navigation/admin_destination.dart';
import '../session/admin_notification.dart';
import '../session/admin_session.dart';
import '../theme/boraq_theme.dart';

/// Page title, search, notifications, language and profile controls.
class BoraqTopBar extends StatelessWidget {
  const BoraqTopBar({
    super.key,
    required this.session,
    required this.unread,
    required this.destination,
    required this.showMenuButton,
    required this.onNavigate,
    required this.onSignOut,
    required this.onSearch,
  });

  final AdminSession session;

  /// Unread notifications, newest first.
  final List<AdminNotification> unread;
  final AdminDestination destination;
  final bool showMenuButton;
  final ValueChanged<AdminDestination> onNavigate;
  final VoidCallback onSignOut;
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: showMenuButton ? BoraqSpacing.md : BoraqSpacing.lg,
        vertical: 12,
      ),
      decoration: const BoxDecoration(
        color: BoraqColors.surface,
        border: Border(bottom: BorderSide(color: BoraqColors.outlineVariant)),
      ),
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isCompact = width < 700;
            final search = _SearchField(
              // Each screen starts with an empty search.
              key: ValueKey(destination),
              onChanged: onSearch,
            );
            final bar = Row(
              spacing: isCompact ? BoraqSpacing.sm : BoraqSpacing.md,
              children: [
                if (showMenuButton)
                  _IconButtonBox(
                    tooltip: 'فتح القائمة',
                    icon: Icons.menu,
                    onPressed: Scaffold.of(context).openDrawer,
                  ),
                Expanded(
                  child: _PageTitle(
                    title: destination.title,
                    breadcrumb: destination.label,
                  ),
                ),
                if (!isCompact)
                  SizedBox(width: width < 860 ? 180 : 256, child: search),
                _NotificationsMenu(unread: unread, onNavigate: onNavigate),
                _LanguageMenu(isCompact: isCompact),
                _ProfileMenu(
                  session: session,
                  isCompact: isCompact,
                  onNavigate: onNavigate,
                  onSignOut: onSignOut,
                ),
              ],
            );
            if (!isCompact) return bar;
            return Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 12,
              children: [bar, search],
            );
          },
        ),
      ),
    );
  }
}

class _PageTitle extends StatelessWidget {
  const _PageTitle({required this.title, required this.breadcrumb});

  final String title;
  final String breadcrumb;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            text: 'الرئيسية  /  ',
            children: [
              TextSpan(
                text: breadcrumb,
                style: BoraqText.labelMd.on(BoraqColors.onSurface),
              ),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: BoraqText.labelMd.on(BoraqColors.onSurfaceVariant),
        ),
        Semantics(
          header: true,
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: BoraqText.headlineMd.on(BoraqColors.onSurface),
          ),
        ),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({super.key, required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: BoraqText.bodyMd.on(BoraqColors.onSurface),
      decoration: InputDecoration(
        hintText: 'ابحث هنا...',
        hintStyle: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
        prefixIcon: const Icon(
          Icons.search,
          size: 18,
          color: BoraqColors.onSurfaceVariant,
        ),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 38,
          minHeight: 38,
        ),
      ),
    );
  }
}

class _NotificationsMenu extends StatelessWidget {
  const _NotificationsMenu({required this.unread, required this.onNavigate});

  static const _shown = 5;

  final List<AdminNotification> unread;
  final ValueChanged<AdminDestination> onNavigate;

  @override
  Widget build(BuildContext context) {
    final count = unread.length;
    return _TopBarMenu(
      menuChildren: [
        _MenuHeader(
          title: 'الإشعارات الحديثة',
          detail: count == 0 ? 'لا جديد' : '$count غير مقروءة',
        ),
        for (final notification in unread.take(_shown))
          MenuItemButton(
            onPressed: () => onNavigate(AdminDestination.notifications),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    BoraqFormat.isolateReferences(notification.title),
                    style: BoraqText.labelMd,
                  ),
                  Text(
                    BoraqFormat.dateAndTime(notification.createdAt),
                    style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        MenuItemButton(
          onPressed: () => onNavigate(AdminDestination.notifications),
          child: const Text('عرض كل الإشعارات'),
        ),
      ],
      builder: (toggle) => Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        largeSize: 20,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        offset: const Offset(-6, -6),
        backgroundColor: BoraqColors.secondary,
        textStyle: BoraqText.labelMd,
        child: _IconButtonBox(
          tooltip: 'الإشعارات ($count غير مقروءة)',
          icon: Icons.notifications_outlined,
          onPressed: toggle,
        ),
      ),
    );
  }
}

class _LanguageMenu extends StatelessWidget {
  const _LanguageMenu({required this.isCompact});

  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    return _TopBarMenu(
      menuChildren: [
        MenuItemButton(
          onPressed: () {},
          trailingIcon: const Icon(Icons.check, size: 16),
          child: const Text('العربية'),
        ),
        // The interface is Arabic-only for now.
        const MenuItemButton(child: Text('English (قريباً)')),
      ],
      builder: (toggle) => isCompact
          ? _IconButtonBox(
              tooltip: 'اللغة',
              icon: Icons.language,
              onPressed: toggle,
            )
          : _DropdownBox(
              onPressed: toggle,
              children: [
                const Icon(
                  Icons.language,
                  size: 18,
                  color: BoraqColors.secondary,
                ),
                Text(
                  'العربية',
                  style: BoraqText.labelMd.on(BoraqColors.onSurface),
                ),
              ],
            ),
    );
  }
}

class _ProfileMenu extends StatelessWidget {
  const _ProfileMenu({
    required this.session,
    required this.isCompact,
    required this.onNavigate,
    required this.onSignOut,
  });

  final AdminSession session;
  final bool isCompact;
  final ValueChanged<AdminDestination> onNavigate;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final avatar = CircleAvatar(
      radius: 14,
      backgroundColor: BoraqColors.primary,
      child: Text(
        session.userInitials,
        style: BoraqText.labelMd.on(BoraqColors.onPrimary),
      ),
    );
    return _TopBarMenu(
      menuChildren: [
        _MenuHeader(
          title: session.userName,
          detail: [session.role.label, ?session.companyCity].join(' • '),
        ),
        MenuItemButton(
          onPressed: () => onNavigate(AdminDestination.settings),
          child: const Text('إعدادات الحساب'),
        ),
        MenuItemButton(
          onPressed: onSignOut,
          style: const ButtonStyle(
            foregroundColor: WidgetStatePropertyAll(BoraqColors.error),
          ),
          child: const Text('تسجيل الخروج'),
        ),
      ],
      builder: (toggle) => Tooltip(
        message: 'حساب ${session.userName}',
        child: isCompact
            ? InkWell(
                onTap: toggle,
                customBorder: const CircleBorder(),
                child: Padding(padding: const EdgeInsets.all(6), child: avatar),
              )
            : _DropdownBox(
                onPressed: toggle,
                children: [
                  avatar,
                  Text(
                    session.userName,
                    style: BoraqText.labelMd.on(BoraqColors.onSurface),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Anchors a menu under a control and hands the control its toggle callback.
class _TopBarMenu extends StatelessWidget {
  const _TopBarMenu({required this.menuChildren, required this.builder});

  final List<Widget> menuChildren;
  final Widget Function(VoidCallback toggle) builder;

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      alignmentOffset: const Offset(0, 8),
      menuChildren: menuChildren,
      builder: (context, controller, _) => builder(
        () => controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}

class _MenuHeader extends StatelessWidget {
  const _MenuHeader({required this.title, required this.detail});

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: BoraqText.labelLg.on(BoraqColors.onSurface)),
          Text(
            detail,
            style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _IconButtonBox extends StatelessWidget {
  const _IconButtonBox({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      style: IconButton.styleFrom(
        fixedSize: const Size.square(40),
        minimumSize: const Size.square(40),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: BoraqColors.onSurface,
        backgroundColor: BoraqColors.surface,
        side: const BorderSide(color: BoraqColors.outlineVariant),
        shape: const RoundedRectangleBorder(borderRadius: BoraqRadius.control),
      ),
    );
  }
}

class _DropdownBox extends StatelessWidget {
  const _DropdownBox({required this.onPressed, required this.children});

  final VoidCallback onPressed;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          ...children,
          const Icon(
            Icons.expand_more,
            size: 16,
            color: BoraqColors.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}
