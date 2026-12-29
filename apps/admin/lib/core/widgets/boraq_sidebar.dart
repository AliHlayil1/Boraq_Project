import 'package:material_ui/material_ui.dart';

import '../session/admin_session.dart';
import '../theme/boraq_theme.dart';
import 'boraq_badge.dart';
import 'boraq_logo_mark.dart';

/// A screen listed in the sidebar.
class BoraqSidebarEntry {
  const BoraqSidebarEntry({
    required this.icon,
    required this.label,
    required this.isSelected,
    this.badgeCount = 0,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final int badgeCount;
  final VoidCallback onTap;
}

/// Navy navigation rail with the application's screens and signed-in user.
class BoraqSidebar extends StatelessWidget {
  const BoraqSidebar({
    super.key,
    required this.session,
    this.tagline = 'إدارة النقل بين المحافظات',
    this.showsCompany = true,
    required this.entries,
    required this.onSignOut,
  });

  static const width = 264.0;
  static final _muted = BoraqColors.onPrimary.withValues(alpha: .75);
  static final _hairline = BoraqColors.onPrimary.withValues(alpha: .15);

  final AdminSession session;

  /// What the application is, under its name.
  final String tagline;
  final bool showsCompany;
  final List<BoraqSidebarEntry> entries;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    // Closes the drawer first when the sidebar is shown inside one.
    void closeThen(VoidCallback action) {
      final scaffold = Scaffold.maybeOf(context);
      if (scaffold?.isDrawerOpen ?? false) scaffold!.closeDrawer();
      action();
    }

    return Material(
      color: BoraqColors.primary,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Column(
                spacing: BoraqSpacing.md,
                children: [
                  _Brand(tagline: tagline),
                  if (showsCompany) _CompanyCard(session: session),
                ],
              ),
            ),
            Divider(color: _hairline),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
                children: [
                  for (final entry in entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: _SidebarItem(
                        icon: entry.icon,
                        label: entry.label,
                        isSelected: entry.isSelected,
                        badgeCount: entry.badgeCount,
                        onTap: () => closeThen(entry.onTap),
                      ),
                    ),
                ],
              ),
            ),
            Divider(color: _hairline),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                spacing: BoraqSpacing.sm,
                children: [
                  _UserTile(session: session),
                  _SidebarItem(
                    icon: Icons.logout_outlined,
                    label: 'تسجيل الخروج',
                    onTap: () => closeThen(onSignOut),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({required this.tagline});

  final String tagline;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: BoraqSpacing.sm,
      children: [
        const BoraqLogoMark(),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                spacing: 6,
                children: [
                  Text(
                    'بُراق',
                    style: BoraqText.titleLg.on(BoraqColors.onPrimary),
                  ),
                  Text(
                    'BORAQ',
                    style: BoraqText.monoMd.on(BoraqColors.accentContainer),
                  ),
                ],
              ),
              Text(tagline, style: BoraqText.bodySm.on(BoraqSidebar._muted)),
            ],
          ),
        ),
      ],
    );
  }
}

class _CompanyCard extends StatelessWidget {
  const _CompanyCard({required this.session});

  final AdminSession session;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: BoraqColors.onPrimary.withValues(alpha: .1),
        borderRadius: BoraqRadius.control,
      ),
      child: Row(
        spacing: BoraqSpacing.sm,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.companyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BoraqText.labelMd.on(BoraqColors.onPrimary),
                ),
                Text(
                  'حساب ${session.role.label}',
                  style: BoraqText.bodySm.on(BoraqSidebar._muted),
                ),
              ],
            ),
          ),
          // Accounts of a suspended company cannot sign in.
          const BoraqBadge(
            label: 'نشطة',
            tone: BoraqTone.accent,
            showDot: true,
          ),
        ],
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({required this.session});

  final AdminSession session;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        spacing: 12,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: BoraqColors.secondary,
            child: Text(
              session.userInitials,
              style: BoraqText.titleMd.on(BoraqColors.onSecondary),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.userName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BoraqText.labelLg.on(BoraqColors.onPrimary),
                ),
                Text(
                  session.role.label,
                  style: BoraqText.bodySm.on(BoraqSidebar._muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isSelected = false,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isSelected;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final foreground = isSelected
        ? BoraqColors.onSecondary
        : BoraqColors.onPrimary.withValues(alpha: .85);
    return Semantics(
      selected: isSelected,
      button: true,
      child: Material(
        color: isSelected ? BoraqColors.secondary : Colors.transparent,
        borderRadius: BoraqRadius.control,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          hoverColor: BoraqColors.onPrimary.withValues(alpha: .1),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              spacing: 12,
              children: [
                Icon(icon, size: 20, color: foreground),
                Expanded(
                  child: Text(
                    label,
                    style: (isSelected ? BoraqText.labelLg : BoraqText.bodyMd)
                        .copyWith(color: foreground, height: 22 / 14),
                  ),
                ),
                if (badgeCount > 0)
                  Badge(
                    label: Text('$badgeCount'),
                    largeSize: 20,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    backgroundColor: BoraqColors.accent,
                    textColor: BoraqColors.onAccent,
                    textStyle: BoraqText.labelMd,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
