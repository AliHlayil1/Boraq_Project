import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';

import '../domain/customer_trip.dart';
import 'account_screen.dart';
import 'auth/confirm_email_screen.dart';
import 'auth/customer_sign_in_screen.dart';
import 'auth/recover_password_screen.dart';
import 'auth/register_screen.dart';
import 'booking/booking_result_screen.dart';
import 'booking/booking_screen.dart';
import 'booking/payment_screen.dart';
import 'booking_details_screen.dart';
import 'bookings_screen.dart';
import 'cancel_booking_screen.dart';
import 'customer_notifications_screen.dart';
import 'customer_password_screen.dart';
import 'customer_providers.dart';
import 'customer_shell.dart';
import 'home_screen.dart';
import 'search_screen.dart';
import 'tickets_screen.dart';
import 'trip_details_screen.dart';
import 'welcome_screen.dart';

const customerTitle = 'بُراق';

abstract final class CustomerPaths {
  static const welcome = '/welcome';
  static const home = '/home';
  static const bookings = '/bookings';
  static const tickets = '/tickets';
  static const account = '/account';
  static const notifications = '/notifications';
  static const password = '/password';
  static const signIn = '/sign-in';
  static const register = '/register';
  static const recover = '/recover';

  static String confirmEmail([String? email]) => Uri(
    path: '/confirm-email',
    queryParameters: email == null ? null : {'email': email},
  ).toString();

  static String trip(String id) => '/trip/$id';
  static String book(String tripId) => '/book/$tripId';
  static String pay(String bookingId) => '/pay/$bookingId';
  static String booked(String bookingId) => '/booked/$bookingId';
  static String booking(String id) => '/booking/$id';
  static String ticket(String bookingId) => '/ticket/$bookingId';
  static String cancel(String bookingId) => '/cancel/$bookingId';

  static String search(TripSearch search) {
    final parameters = {
      'from': ?search.origin,
      'to': ?search.destination,
      if (search.day case final day?)
        'day': day.toIso8601String().substring(0, 10),
      'company': ?search.companyId,
    };
    return Uri(
      path: '/search',
      queryParameters: parameters.isEmpty ? null : parameters,
    ).toString();
  }

  static TripSearch searchOf(Uri uri) => (
    origin: uri.queryParameters['from'],
    destination: uri.queryParameters['to'],
    day: DateTime.tryParse(uri.queryParameters['day'] ?? ''),
    companyId: uri.queryParameters['company'],
  );
}

/// Opens sign-in for visitors. Returns whether there is a session afterwards.
Future<bool> ensureSignedIn(BuildContext context, WidgetRef ref) async {
  if (ref.read(sessionProvider) != null) return true;
  return await context.push<bool>(CustomerPaths.signIn) ?? false;
}

/// Leaves a sign-in page once there is a session, back to what needed it.
void finishSignIn(BuildContext context) =>
    context.canPop() ? context.pop(true) : context.go(CustomerPaths.home);

/// Visitors may browse. Pages about bookings are opened after
/// [ensureSignedIn], and left when the session ends.
final customerRouterProvider = Provider<GoRouter>((ref) {
  String id(GoRouterState state) => state.pathParameters['id']!;

  final router = GoRouter(
    redirect: (_, state) => state.uri.path == '/'
        ? ref.read(welcomeMemoryProvider).isSeen
              ? CustomerPaths.home
              : CustomerPaths.welcome
        : null,
    onException: (_, _, router) => router.go('/'),
    routes: [
      // Always redirected.
      GoRoute(path: '/', builder: (_, _) => const SizedBox.shrink()),
      GoRoute(
        path: CustomerPaths.welcome,
        builder: (_, _) => const WelcomeScreen(),
      ),
      ShellRoute(
        builder: (_, state, child) =>
            CustomerShell(path: state.uri.path, child: child),
        routes: [
          for (final (path, screen) in const [
            (CustomerPaths.home, HomeScreen()),
            (CustomerPaths.bookings, BookingsScreen()),
            (CustomerPaths.tickets, TicketsScreen()),
            (CustomerPaths.account, AccountScreen()),
          ])
            GoRoute(
              path: path,
              pageBuilder: (_, state) =>
                  NoTransitionPage(key: state.pageKey, child: screen),
            ),
        ],
      ),
      GoRoute(
        path: '/search',
        builder: (_, state) =>
            SearchScreen(search: CustomerPaths.searchOf(state.uri)),
      ),
      GoRoute(
        path: '/confirm-email',
        builder: (_, state) =>
            ConfirmEmailScreen(email: state.uri.queryParameters['email']),
      ),
      for (final (path, screen) in const [
        (CustomerPaths.signIn, CustomerSignInScreen()),
        (CustomerPaths.register, RegisterScreen()),
        (CustomerPaths.recover, RecoverPasswordScreen()),
        (CustomerPaths.notifications, CustomerNotificationsScreen()),
        (CustomerPaths.password, CustomerPasswordScreen()),
      ])
        GoRoute(path: path, builder: (_, _) => screen),
      for (final (path, screen) in <(String, Widget Function(String))>[
        ('/trip/:id', (id) => TripDetailsScreen(tripId: id)),
        ('/book/:id', (id) => BookingScreen(tripId: id)),
        ('/pay/:id', (id) => PaymentScreen(bookingId: id)),
        ('/booked/:id', (id) => BookingResultScreen(bookingId: id)),
        ('/booking/:id', (id) => BookingDetailsScreen(bookingId: id)),
        ('/ticket/:id', (id) => TicketScreen(bookingId: id)),
        ('/cancel/:id', (id) => CancelBookingScreen(bookingId: id)),
      ])
        GoRoute(path: path, builder: (_, state) => screen(id(state))),
    ],
  );
  ref
    ..listen(sessionProvider, (previous, session) {
      if (previous != null && session == null) router.go(CustomerPaths.home);
    })
    ..onDispose(router.dispose);
  return router;
});
