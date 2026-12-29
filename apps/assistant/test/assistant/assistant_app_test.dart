import 'package:boraq_assistant/assistant/domain/assistant_repository.dart';
import 'package:boraq_shared/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/assistant_app.dart';

import 'package:boraq_test_support/fake_auth_repository.dart';
import 'package:boraq_test_support/load_fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  late TestAssistantRepository repository;
  late ValueChanged<String> scan;
  setUp(() => repository = TestAssistantRepository());

  Future<void> open(
    WidgetTester tester, {
    FakeAuthRepository? auth,
    Size size = const Size(390, 1600),
    Future<bool> Function(String)? dial,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      assistantApp(
        auth: auth,
        repository: repository,
        camera: (onCode) => scan = onCode,
        dial: dial,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) =>
      tap(tester, find.byKey(ValueKey(key)));

  Future<void> openCurrentTrip(WidgetTester tester) =>
      tap(tester, find.text('الرحلة الحالية'));

  Future<void> scanCode(WidgetTester tester, String code) async {
    scan(code);
    await tester.pumpAndSettle();
  }

  bool isEnabled(WidgetTester tester, String key) =>
      tester.widget<ButtonStyleButton>(find.byKey(ValueKey(key))).enabled;

  testWidgets('home shows the current, upcoming and past trips', (
    tester,
  ) async {
    await open(tester);
    for (final text in [
      'رامي الخطيب',
      'مساعد السائق • شركة الشام للنقل البري',
      'رحلتان اليوم',
      '#TRP-401',
      '\u20661 / 4\u2069',
      'الرحلات القادمة',
      '#TRP-408',
      'الرحلات السابقة',
      '#TRP-390',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    await tapKey(tester, 'trip-#TRP-390');
    expect(find.text('ماهر الصباغ'), findsOneWidget);
    expect(find.byKey(const ValueKey('scan-ticket')), findsNothing);
    expect(isEnabled(tester, 'start-trip'), isFalse);
    expect(isEnabled(tester, 'end-trip'), isFalse);
  });

  testWidgets('a trip shows its stops, driver and all passengers', (
    tester,
  ) async {
    String? dialled;
    await open(
      tester,
      dial: (phone) async {
        dialled = phone;
        return false;
      },
    );
    await openCurrentTrip(tester);
    expect(find.text('استراحة النبك'), findsOneWidget);
    expect(find.text('استراحة 20 دقيقة'), findsOneWidget);
    await tapKey(tester, 'call-driver');
    expect(dialled, '+963944128390');
    expect(find.text('تعذّر فتح تطبيق الهاتف'), findsOneWidget);

    // Only the first three, by seat.
    expect(find.text('وائل درويش'), findsOneWidget);
    expect(find.text('نور شامي'), findsNothing);
    await tapKey(tester, 'all-passengers');
    expect(find.text('نور شامي'), findsOneWidget);
    expect(find.text('صعد 1 من 4'), findsOneWidget);
    // Boarding needs the ticket.
    expect(find.text('تأكيد الصعود'), findsNothing);
    expect(find.byKey(const ValueKey('scan-ticket')), findsOneWidget);
  });

  testWidgets('a ticket boards each passenger once', (tester) async {
    await open(tester);
    await openCurrentTrip(tester);
    await tapKey(tester, 'scan-ticket');
    await scanCode(tester, 'ticket-1');
    expect(find.text('التذكرة صالحة'), findsOneWidget);
    expect(find.text('تأكيد الصعود'), findsNWidgets(2));

    await tapKey(tester, 'board-p-1');
    expect(find.text('تأكيد الصعود'), findsOneWidget);
    // Someone else confirmed this one in the meantime.
    repository.refusal = AssistantRefusal.alreadyBoarded;
    await tapKey(tester, 'board-p-2');
    expect(find.text('سبق تأكيد صعود هالة حداد'), findsOneWidget);
    expect(find.text('صعد كل ركاب هذا الحجز.'), findsOneWidget);
    repository.refusal = null;

    await tapKey(tester, 'scan-another');
    expect(find.byKey(const ValueKey('camera')), findsOneWidget);
    await scanCode(tester, 'ticket-2');
    expect(find.text('صعد كل ركاب هذا الحجز.'), findsOneWidget);
    expect(find.text('تأكيد الصعود'), findsNothing);
  });

  testWidgets('the list counts a passenger boarded by ticket', (tester) async {
    await open(tester);
    await openCurrentTrip(tester);
    await tapKey(tester, 'scan-ticket');
    await scanCode(tester, 'ticket-1');
    await tapKey(tester, 'board-p-1');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('صعد 2 من 4'), findsOneWidget);
  });

  testWidgets('unusable tickets say why and board nobody', (tester) async {
    await open(tester);
    await openCurrentTrip(tester);
    await tapKey(tester, 'scan-ticket');
    await scanCode(tester, 'unknown');
    expect(find.textContaining('التذكرة غير صالحة'), findsOneWidget);
    expect(find.byKey(const ValueKey('retry-ticket')), findsNothing);

    await tapKey(tester, 'scan-another');
    await scanCode(tester, 'ticket-3');
    expect(find.textContaining('هذه التذكرة لرحلة أخرى'), findsOneWidget);
    expect(find.textContaining('#TRP-408'), findsOneWidget);
    expect(find.text('تأكيد الصعود'), findsNothing);

    await tapKey(tester, 'scan-another');
    repository.isOffline = true;
    await scanCode(tester, 'ticket-1');
    expect(find.textContaining('تعذّر التحقق من التذكرة'), findsOneWidget);
    repository.isOffline = false;
    await tapKey(tester, 'retry-ticket');
    expect(find.text('التذكرة صالحة'), findsOneWidget);

    repository.isOffline = true;
    await tapKey(tester, 'board-p-1');
    expect(find.textContaining('تعذّر تأكيد الصعود'), findsOneWidget);
    expect(find.text('تأكيد الصعود'), findsNWidgets(2));
  });

  testWidgets('starting and ending ask first and warn about the missing', (
    tester,
  ) async {
    await open(tester);
    await openCurrentTrip(tester);
    expect(isEnabled(tester, 'end-trip'), isFalse);
    await tapKey(tester, 'start-trip');
    expect(find.text('لم يصعد 3 من 4 ركاب.'), findsOneWidget);
    await tap(tester, find.text('تراجع'));
    expect(isEnabled(tester, 'start-trip'), isTrue);

    await tapKey(tester, 'start-trip');
    repository.refusal = AssistantRefusal.tripChanged;
    await tapKey(tester, 'confirm-trip-action');
    expect(find.textContaining('تغيّرت حالة هذه الرحلة'), findsOneWidget);
    repository.refusal = null;
    await tapKey(tester, 'confirm-trip-action');
    expect(find.text('بدأت الرحلة'), findsOneWidget);
    expect(find.textContaining('بدأت الرحلة 2026/12/25'), findsOneWidget);
    expect(isEnabled(tester, 'start-trip'), isFalse);

    await tapKey(tester, 'end-trip');
    await tapKey(tester, 'confirm-trip-action');
    // The next trip takes its place.
    expect(find.textContaining('#TRP-408'), findsOneWidget);
    expect(isEnabled(tester, 'start-trip'), isTrue);
  });

  testWidgets('a failed load offers a working retry', (tester) async {
    repository.isOffline = true;
    await open(tester);
    repository.isOffline = false;
    await tap(tester, find.text('إعادة المحاولة'));
    expect(find.text('#TRP-401'), findsOneWidget);
  });

  testWidgets('back leads to the home screen first', (tester) async {
    await open(tester);
    await openCurrentTrip(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('الرحلات القادمة'), findsOneWidget);
  });

  testWidgets('sign-in refuses other accounts and opens home', (tester) async {
    final auth = FakeAuthRepository.signedOut()
      ..account = assistantSession
      ..signInFailure = SignInFailure.wrongApplication;
    await open(tester, auth: auth);
    await tester.enterText(find.byKey(const ValueKey('sign-in-email')), 'a@b');
    await tester.enterText(
      find.byKey(const ValueKey('sign-in-password')),
      'correct',
    );
    await tapKey(tester, 'sign-in-submit');
    expect(find.text('هذا الحساب ليس حساب مساعد سائق'), findsOneWidget);
    auth.signInFailure = null;
    await tapKey(tester, 'sign-in-submit');
    expect(find.text('الرحلات القادمة'), findsOneWidget);
  });

  testWidgets('profile changes the password and signs out', (tester) async {
    final auth = FakeAuthRepository(saved: assistantSession);
    await open(tester, auth: auth);
    await tap(tester, find.text('الملف الشخصي'));
    expect(find.textContaining('rami@example.com'), findsOneWidget);
    await tapKey(tester, 'change-password');
    for (final (field, value) in [
      ('current', 'correct'),
      ('new', 'long enough'),
      ('repeated', 'long enough'),
    ]) {
      await tester.enterText(find.byKey(ValueKey('password-$field')), value);
    }
    await tapKey(tester, 'save-password');
    expect(auth.password, 'long enough');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tapKey(tester, 'sign-out');
    expect(find.byKey(const ValueKey('sign-in-submit')), findsOneWidget);
  });

  // An overflow raises a FlutterError, which fails the test.
  for (final (width, scale) in [(320.0, 1.0), (390.0, 1.3), (800.0, 1.0)]) {
    testWidgets('every screen fits ${width.toInt()}px at text ×$scale', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final auth = FakeAuthRepository(saved: assistantSession);
      await open(tester, auth: auth, size: Size(width, 640));
      await openCurrentTrip(tester);
      await tapKey(tester, 'start-trip');
      await tap(tester, find.text('تراجع'));
      await tapKey(tester, 'all-passengers');
      await tapKey(tester, 'scan-ticket');
      await scanCode(tester, 'ticket-1');
      expect(find.text('التذكرة صالحة'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tap(tester, find.text('الملف الشخصي'));
      await tapKey(tester, 'sign-out');
      expect(find.byKey(const ValueKey('sign-in-submit')), findsOneWidget);
    });
  }
}
