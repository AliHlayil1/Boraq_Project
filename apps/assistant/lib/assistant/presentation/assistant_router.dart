import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';

import 'assistant_shell.dart';
import 'home_screen.dart';
import 'password_screen.dart';
import 'profile_screen.dart';
import 'scan_screen.dart';
import 'sign_in_screen.dart';
import 'trip_passengers_screen.dart';
import 'trip_screen.dart';

const assistantTitle = 'بُراق - مساعد السائق';

abstract final class AssistantPaths {
  static const signIn = '/sign-in';
  static const home = '/home';
  static const currentTrip = '/current-trip';
  static const profile = '/profile';
  static const password = '/password';

  static String trip(String id) => '/trip/$id';
  static String passengers(String id) => '/passengers/$id';
  static String scan(String id) => '/scan/$id';
}

/// Without a session only sign-in opens.
final assistantRouterProvider = Provider<GoRouter>((ref) {
  final sessionChanges = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => sessionChanges.value++);

  String id(GoRouterState state) => state.pathParameters['id']!;

  final router = GoRouter(
    refreshListenable: sessionChanges,
    redirect: (_, state) {
      final path = state.uri.path;
      if (ref.read(sessionProvider) == null) {
        return path == AssistantPaths.signIn ? null : AssistantPaths.signIn;
      }
      return path == '/' || path == AssistantPaths.signIn
          ? AssistantPaths.home
          : null;
    },
    onException: (_, _, router) => router.go('/'),
    routes: [
      // Always redirected.
      GoRoute(path: '/', builder: (_, _) => const SizedBox.shrink()),
      GoRoute(
        path: AssistantPaths.signIn,
        builder: (_, _) => const AssistantSignInScreen(),
      ),
      ShellRoute(
        builder: (_, state, child) =>
            AssistantShell(path: state.uri.path, child: child),
        routes: [
          for (final (path, screen) in const [
            (AssistantPaths.home, HomeScreen()),
            (AssistantPaths.currentTrip, TripScreen()),
            (AssistantPaths.profile, ProfileScreen()),
          ])
            GoRoute(
              path: path,
              pageBuilder: (_, state) =>
                  NoTransitionPage(key: state.pageKey, child: screen),
            ),
        ],
      ),
      GoRoute(
        path: '/trip/:id',
        builder: (_, state) => TripScreen(tripId: id(state)),
      ),
      GoRoute(
        path: '/passengers/:id',
        builder: (_, state) => TripPassengersScreen(tripId: id(state)),
      ),
      GoRoute(
        path: '/scan/:id',
        builder: (_, state) => ScanScreen(tripId: id(state)),
      ),
      GoRoute(
        path: AssistantPaths.password,
        builder: (_, _) => const PasswordScreen(),
      ),
    ],
  );
  ref
    ..onDispose(router.dispose)
    ..onDispose(sessionChanges.dispose);
  return router;
});
