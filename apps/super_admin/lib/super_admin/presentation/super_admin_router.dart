import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';

import 'admins_screen.dart';
import 'companies_screen.dart';
import 'company_screen.dart';
import 'dashboard_screen.dart';
import 'profile_screen.dart';
import 'sign_in_screen.dart';
import 'super_admin_shell.dart';

const superAdminTitle = 'بُراق | إدارة المنصة';

/// The screens, in sidebar order.
enum PlatformDestination {
  dashboard('لوحة التحكم', Icons.dashboard_outlined, 'نظرة عامة على المنصة'),
  companies('الشركات', Icons.apartment_outlined, 'إدارة شركات النقل'),
  admins('مدراء الشركات', Icons.group_outlined, 'حسابات مدراء الشركات'),
  profile('الملف الشخصي', Icons.person_outline, 'الملف الشخصي');

  const PlatformDestination(this.label, this.icon, this.title);

  final String label;
  final IconData icon;
  final String title;

  String get path => '/$name';
}

String companyPath(String id) => '${PlatformDestination.companies.path}/$id';

const _signInPath = '/sign-in';

/// Without a session only sign-in opens.
final superAdminRouterProvider = Provider<GoRouter>((ref) {
  final sessionChanges = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => sessionChanges.value++);

  Page<void> page(GoRouterState state, Widget child) =>
      NoTransitionPage(key: state.pageKey, child: child);

  final router = GoRouter(
    refreshListenable: sessionChanges,
    redirect: (_, state) {
      final path = state.uri.path;
      if (ref.read(sessionProvider) == null) {
        return path == _signInPath ? null : _signInPath;
      }
      return path == '/' || path == _signInPath
          ? PlatformDestination.dashboard.path
          : null;
    },
    onException: (_, _, router) => router.go('/'),
    routes: [
      // Always redirected.
      GoRoute(path: '/', builder: (_, _) => const SizedBox.shrink()),
      GoRoute(
        path: _signInPath,
        pageBuilder: (_, state) => page(state, const SuperAdminSignInScreen()),
      ),
      ShellRoute(
        pageBuilder: (_, state, child) => page(
          state,
          SuperAdminShell(
            destination: PlatformDestination.values.firstWhere(
              (it) => it.name == state.uri.pathSegments.first,
            ),
            child: child,
          ),
        ),
        routes: [
          for (final (destination, screen) in const [
            (PlatformDestination.dashboard, PlatformDashboardScreen()),
            (PlatformDestination.companies, CompaniesScreen()),
            (PlatformDestination.admins, AdminsScreen()),
            (PlatformDestination.profile, PlatformProfileScreen()),
          ])
            GoRoute(
              path: destination.path,
              pageBuilder: (_, state) => page(state, screen),
            ),
          GoRoute(
            path: companyPath(':id'),
            pageBuilder: (_, state) =>
                page(state, CompanyScreen(id: state.pathParameters['id']!)),
          ),
        ],
      ),
    ],
  );
  ref
    ..onDispose(router.dispose)
    ..onDispose(sessionChanges.dispose);
  return router;
});
