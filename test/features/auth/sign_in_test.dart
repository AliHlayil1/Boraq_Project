import 'package:boraq_project/core/session/admin_session.dart';
import 'package:boraq_project/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/load_fonts.dart';
import '../../support/test_app.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> pumpApp(
    WidgetTester tester,
    FakeAuthRepository auth, {
    Size size = const Size(1280, 1200),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(testApp(auth: auth));
    await tester.pumpAndSettle();
  }

  Future<void> signIn(WidgetTester tester, String password) async {
    await tester.enterText(
      find.byKey(const ValueKey('sign-in-email')),
      ' admin@example.com ',
    );
    await tester.enterText(
      find.byKey(const ValueKey('sign-in-password')),
      password,
    );
    await tester.tap(find.byKey(const ValueKey('sign-in-submit')));
    await tester.pumpAndSettle();
  }

  final signInButton = find.byKey(const ValueKey('sign-in-submit'));

  testWidgets('both fields are needed, and a wrong password is explained', (
    tester,
  ) async {
    await pumpApp(tester, FakeAuthRepository.signedOut());
    await tester.tap(signInButton);
    await tester.pumpAndSettle();
    expect(find.text('هذا الحقل مطلوب'), findsNWidgets(2));

    await signIn(tester, 'wrong');
    expect(
      find.text('البريد الإلكتروني أو كلمة المرور غير صحيحة'),
      findsOneWidget,
    );
    expect(find.text('admin@example.com'), findsNothing);
    expect(find.text(' admin@example.com '), findsOneWidget);
  });

  testWidgets('signing in opens trips under the real name and role', (
    tester,
  ) async {
    final auth = FakeAuthRepository.signedOut()
      ..account = staffSession(AdminRole.employee);
    await pumpApp(tester, auth);
    await signIn(tester, 'correct');
    expect(find.text('إدارة الرحلات'), findsOneWidget);
    expect(find.text('ليلى حسن'), findsNWidgets(2));
    expect(find.text('حساب موظف'), findsOneWidget);
    // The dashboard has no real figures yet, so it does not open.
    await tester.tap(find.text('لوحة التحكم'));
    await tester.pumpAndSettle();
    expect(find.textContaining('قيد التطوير'), findsOneWidget);
  });

  testWidgets('a refused account is signed out again and told why', (
    tester,
  ) async {
    final auth = FakeAuthRepository.signedOut()
      ..signInFailure = SignInFailure.notDashboardUser;
    await pumpApp(tester, auth);
    await signIn(tester, 'correct');
    expect(
      find.text('هذا الحساب غير مخصص للوحة إدارة الشركات'),
      findsOneWidget,
    );
    expect(auth.signOutCount, 1);
  });

  testWidgets('a saved session of a deactivated account is refused', (
    tester,
  ) async {
    await pumpApp(
      tester,
      FakeAuthRepository()..restoreFailure = SignInFailure.accountInactive,
    );
    expect(signInButton, findsOneWidget);
    expect(find.text('هذا الحساب متوقف، راجع إدارة شركتك'), findsOneWidget);
  });

  testWidgets('being offline keeps the session and offers a retry', (
    tester,
  ) async {
    final auth = FakeAuthRepository()
      ..restoreFailure = SignInFailure.unavailable;
    await pumpApp(tester, auth);
    expect(auth.signOutCount, 0);
    auth.restoreFailure = null;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('إدارة الرحلات'), findsOneWidget);
  });

  testWidgets('signing out returns to sign-in, even when offline', (
    tester,
  ) async {
    await pumpApp(tester, FakeAuthRepository());
    await tester.tap(find.text('تسجيل الخروج'));
    await tester.pumpAndSettle();
    expect(signInButton, findsOneWidget);
    expect(find.text('إدارة الرحلات'), findsNothing);
  });

  testWidgets('an expired session closes open dialogs too', (tester) async {
    final auth = FakeAuthRepository();
    await pumpApp(tester, auth);
    await tester.tap(find.byKey(const ValueKey('details-#TRP-401')));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    auth.ended.add(null);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(signInButton, findsOneWidget);
  });

  Future<void> openAddress(WidgetTester tester, String address) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter/navigation',
      const JSONMethodCodec().encodeMethodCall(
        MethodCall('pushRouteInformation', {'location': address}),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();
  }

  testWidgets('addresses open their screen, but only when signed in', (
    tester,
  ) async {
    await pumpApp(tester, FakeAuthRepository());
    await openAddress(tester, '/buses');
    expect(find.text('إدارة الحافلات'), findsOneWidget);
    await openAddress(tester, '/no-such-page');
    expect(find.text('إدارة الرحلات'), findsOneWidget);
    // Built only in the demo app.
    await openAddress(tester, '/dashboard');
    expect(find.text('إدارة الرحلات'), findsOneWidget);

    await tester.tap(find.text('تسجيل الخروج'));
    await tester.pumpAndSettle();
    await openAddress(tester, '/buses');
    expect(signInButton, findsOneWidget);
  });

  testWidgets('the first address survives restoring the session', (
    tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/buses';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await pumpApp(tester, FakeAuthRepository());
    expect(find.text('إدارة الحافلات'), findsOneWidget);
  });

  testWidgets('the sign-in card fits a small phone', (tester) async {
    await pumpApp(
      tester,
      FakeAuthRepository.signedOut(),
      size: const Size(320, 480),
    );
    expect(tester.takeException(), isNull);
  });

  test('initials skip the Arabic article', () {
    AdminSession named(String name) => AdminSession(
      companyName: '',
      companyCity: null,
      userName: name,
      role: AdminRole.employee,
      unreadNotifications: 0,
      latestNotifications: const [],
    );
    expect(named('أحمد المنصور').userInitials, 'أم');
    expect(named('ليلى').userInitials, 'ل');
    expect(named('').userInitials, '');
  });
}
