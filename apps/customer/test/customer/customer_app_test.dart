import 'dart:async';

import 'package:boraq_customer/customer/data/demo_customer_accounts.dart';
import 'package:boraq_customer/customer/presentation/customer_providers.dart';
import 'package:boraq_shared/core/session/admin_notification.dart';
import 'package:boraq_shared/features/auth/domain/repositories/auth_repository.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking_draft.dart';
import 'package:boraq_shared/features/notifications/data/repositories/demo_notifications_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/customer_app.dart';

import 'package:boraq_test_support/fake_auth_repository.dart';
import 'package:boraq_test_support/load_fonts.dart';
import 'package:boraq_test_support/pump_screen.dart';

class _LiveNotifications extends DemoNotificationsRepository {
  final _arrivals = StreamController<void>.broadcast();
  final _arrived = <AdminNotification>[];

  @override
  Stream<void> watchArrivals() => _arrivals.stream;

  @override
  Future<List<AdminNotification>> loadNotifications() async => _arrived;

  void receive(String title) {
    _arrived.add(
      AdminNotification(
        id: title,
        title: title,
        content: 'تم تأكيد حجزك رقم 12.',
        isRead: false,
        createdAt: DateTime(2026, 12, 29, 10),
      ),
    );
    _arrivals.add(null);
  }
}

void main() {
  setUpAll(loadAppFonts);

  Future<void> open(
    WidgetTester tester, {
    FakeAuthRepository? auth,
    TestCustomerRepository? repository,
    WelcomeMemory? welcome,
    _LiveNotifications? notifications,
    Size size = const Size(390, 844),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      customerApp(
        auth: auth,
        repository: repository,
        welcome: welcome,
        notifications: notifications,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  Future<void> tab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Opens tomorrow's trip t4, a 2+2 bus with seats 1, 2, 7, 8 and 15 taken.
  Future<void> openTrip(WidgetTester tester) async {
    await tester.tapKey('any-day');
    await tester.tapKey('search');
    await tester.tapKey('trip-t4');
  }

  Future<void> pickSeats(WidgetTester tester, List<String> seats) async {
    for (final seat in seats) {
      await tester.tapOn(find.text(seat).first);
    }
  }

  Future<void> fill(WidgetTester tester, int index, String name) async {
    await tester.enter('passenger-$index-name', name);
    await tester.enter('passenger-$index-phone', '0944');
    await tester.enter('passenger-$index-nationalId', '010$index');
  }

  Future<void> signIn(WidgetTester tester) async {
    await tester.enter('sign-in-email', 'a@example.com');
    await tester.enter('sign-in-password', 'correct');
    await tester.tapKey('sign-in-submit');
  }

  Text textOf(WidgetTester tester, String key) => tester.widget<Text>(
    find.descendant(of: find.byKey(ValueKey(key)), matching: find.byType(Text)),
  );

  testWidgets('the welcome page is remembered', (tester) async {
    var isMarked = false;
    await open(
      tester,
      auth: visitor(),
      welcome: WelcomeMemory(
        isSeen: false,
        markSeen: () async => isMarked = true,
      ),
    );
    expect(find.text('اكتشف الرحلات المتاحة'), findsOneWidget);
    await tester.tapKey('start');
    expect(isMarked, isTrue);
    expect(find.text('إلى أين وجهتك القادمة؟'), findsOneWidget);
  });

  testWidgets('a visitor browses, and signs in only to book', (tester) async {
    await open(tester, auth: visitor());
    expect(find.byKey(const ValueKey('open-notifications')), findsNothing);
    await openTrip(tester);
    expect(find.text('404-د'), findsOneWidget);
    expect(find.text('استراحة النبك'), findsOneWidget);
    expect(find.textContaining('يتطلب إكمال الحجز'), findsOneWidget);

    await tester.tapKey('book-trip');
    await signIn(tester);
    // Straight to the seats, and back to the trip rather than to sign-in.
    expect(find.text('خطوة 1 من 4'), findsOneWidget);
    await back(tester);
    expect(find.text('تفاصيل الرحلة'), findsOneWidget);
  });

  testWidgets('tabs of a visitor ask to sign in', (tester) async {
    await open(tester, auth: visitor());
    for (final label in ['حجوزاتي', 'تذاكري', 'حسابي']) {
      await tab(tester, label);
      expect(find.text('سجّل الدخول أولاً'), findsOneWidget, reason: label);
    }
    await tester.tapKey('prompt-sign-in');
    await signIn(tester);
    expect(find.text('معلومات الحساب'), findsOneWidget);
  });

  testWidgets('searching by city, day and company', (tester) async {
    await open(tester);
    await tester.choose('search-from', 'دمشق');
    await tester.choose('search-to', 'دمشق');
    await tester.tapKey('search');
    expect(find.text('اختر وجهة مختلفة عن مدينة الانطلاق'), findsOneWidget);
    await tester.choose('search-to', 'حلب');
    await tester.tapKey('search');
    expect(find.text('من دمشق إلى حلب'), findsOneWidget);
    expect(find.byKey(const ValueKey('trip-t1')), findsOneWidget);
    expect(find.byKey(const ValueKey('trip-t3')), findsNothing);

    await tester.tapKey('edit-search');
    await tester.tapKey('any-day');
    await tester.choose('search-company', 'الساحل');
    await tester.tapKey('search');
    expect(find.byKey(const ValueKey('trip-t4')), findsOneWidget);
    expect(find.byKey(const ValueKey('trip-t1')), findsNothing);
  });

  testWidgets('a search without trips offers every day', (tester) async {
    await open(tester);
    await tester.choose('search-from', 'حلب');
    await tester.tapKey('search');
    expect(find.text('لا توجد رحلات متاحة'), findsOneWidget);
    await tester.tapKey('search-any-day');
    expect(find.byKey(const ValueKey('trip-t5')), findsOneWidget);
  });

  testWidgets('booking chosen seats, paying after a failure', (tester) async {
    final repository = TestCustomerRepository();
    await open(tester, repository: repository);
    await openTrip(tester);
    await tester.tapKey('book-trip');
    await pickSeats(tester, ['3', '4', '2']);
    expect(find.text('المقاعد: 3، 4'), findsOneWidget);
    await tester.tapKey('to-passengers');

    // The first passenger is the owner of the account.
    expect(find.text('محمد خالد العلي'), findsOneWidget);
    await tester.tapKey('to-summary');
    expect(find.text('خطوة 2 من 4'), findsOneWidget);
    await tester.enter('passenger-0-nationalId', '0101');
    await fill(tester, 1, 'سارة العلي');
    await tester.tapKey('to-summary');
    expect(find.text('160,000 ل.س'), findsOneWidget);
    expect(find.text('الدفع بعملات أخرى غير متاح'), findsOneWidget);

    await tester.tapKey('to-payment');
    expect(
      [for (final passenger in repository.booked!) passenger.seatNumber],
      ['3', '4'],
    );
    expect(repository.booked!.last.name, 'سارة العلي');
    expect(
      find.text('الدفع الفعلي عبر ShamCash غير متاح حالياً'),
      findsOneWidget,
    );
    await tester.tapKey('pay-fails');
    expect(find.text('تعذّر إتمام الدفع'), findsOneWidget);
    await tester.tapKey('pay');
    expect(find.text('تم استلام طلب الحجز'), findsOneWidget);
    expect(find.text('بانتظار تأكيد الشركة'), findsOneWidget);
    await tester.tapKey('to-bookings');
    expect(find.byKey(const ValueKey('booking-b9000')), findsOneWidget);
  });

  testWidgets('no more than six seats', (tester) async {
    await open(tester);
    await openTrip(tester);
    await tester.tapKey('book-trip');
    await pickSeats(tester, ['3', '4', '5', '6', '9', '10', '11']);
    expect(find.text('المقاعد: 3، 4، 5، 6، 9، 10'), findsOneWidget);
    expect(find.textContaining('6 مقاعد فقط'), findsOneWidget);
  });

  testWidgets('automatic seats, and paying later', (tester) async {
    final repository = TestCustomerRepository();
    await open(tester, repository: repository);
    await openTrip(tester);
    await tester.tapKey('book-trip');
    await tester.tapOn(find.text('اختيار تلقائي'));
    await tester.tapKey('more');
    await tester.tapKey('to-passengers');
    await tester.enter('passenger-0-nationalId', '0101');
    await fill(tester, 1, 'سارة');
    await tester.tapKey('to-summary');
    await tester.tapKey('to-payment');
    expect(
      [for (final passenger in repository.booked!) passenger.seatNumber],
      [null, null],
    );
    expect(find.textContaining('المقاعد: 3، 4'), findsOneWidget);

    await back(tester);
    await back(tester);
    await back(tester);
    await tab(tester, 'حجوزاتي');
    await tester.tapKey('pay-b9000');
    await tester.tapKey('pay');
    expect(find.text('تم استلام طلب الحجز'), findsOneWidget);
  });

  testWidgets('changing the number of passengers keeps what was entered', (
    tester,
  ) async {
    final repository = TestCustomerRepository();
    await open(tester, repository: repository);
    await openTrip(tester);
    await tester.tapKey('book-trip');
    await pickSeats(tester, ['3', '4']);
    await tester.tapKey('to-passengers');
    await fill(tester, 1, 'سارة');
    await tester.tapKey('add-passenger');
    await pickSeats(tester, ['5']);
    await tester.tapKey('to-passengers');
    await fill(tester, 2, 'ليلى');
    // Removing the account's owner leaves the others with their seats.
    await tester.tapKey('remove-passenger-0');
    await tester.tapKey('to-summary');
    await tester.tapKey('to-payment');
    expect(
      [for (final it in repository.booked!) (it.name, it.seatNumber)],
      [('سارة', '4'), ('ليلى', '5')],
    );
  });

  testWidgets('a seat taken meanwhile is given back and explained', (
    tester,
  ) async {
    final repository = TestCustomerRepository()..takenMeanwhile = '3';
    await open(tester, repository: repository);
    await openTrip(tester);
    await tester.tapKey('book-trip');
    await pickSeats(tester, ['3', '4']);
    await tester.tapKey('to-passengers');
    await tester.enter('passenger-0-nationalId', '0101');
    await fill(tester, 1, 'سارة');
    await tester.tapKey('to-summary');
    await tester.tapKey('to-payment');
    expect(find.text('خطوة 1 من 4'), findsOneWidget);
    expect(find.textContaining('لم يعد متاحاً'), findsOneWidget);
    expect(find.text('المقاعد: 4'), findsOneWidget);
  });

  testWidgets('a refused or unanswered booking says what to do', (
    tester,
  ) async {
    final repository = TestCustomerRepository();
    await open(tester, repository: repository);
    await openTrip(tester);
    await tester.tapKey('book-trip');
    await pickSeats(tester, ['3']);
    await tester.tapKey('to-passengers');
    await tester.enter('passenger-0-nationalId', '0101');
    await tester.tapKey('to-summary');
    repository.refusal = BookingRefusal.bookingsStopped;
    await tester.tapKey('to-payment');
    expect(find.textContaining('أوقفت شركة النقل'), findsOneWidget);
    repository
      ..refusal = null
      ..isOffline = true;
    await tester.tapKey('to-payment');
    expect(find.textContaining('راجع «حجوزاتي»'), findsOneWidget);
  });

  testWidgets('tickets show one code per confirmed booking', (tester) async {
    await open(tester);
    await tab(tester, 'تذاكري');
    expect(find.byKey(const ValueKey('ticket-card-b1')), findsOneWidget);
    expect(find.byKey(const ValueKey('ticket-card-b2')), findsNothing);
    expect(find.text('سارة خالد العلي'), findsOneWidget);
    expect(find.text('لا تتوفر تذكرة منفصلة لكل مسافر'), findsOneWidget);
    expect(find.textContaining('حجز واحد'), findsOneWidget);
  });

  testWidgets('live tracking says it is not available', (tester) async {
    await open(tester);
    await tab(tester, 'حجوزاتي');
    await tester.tapKey('track-b1');
    expect(find.text('التتبع المباشر غير متاح حالياً'), findsOneWidget);
    await tester.tapKey('close-unavailable');
    await tester.tapKey('booking-b1');
    await tester.tapKey('track');
    expect(find.text('التتبع المباشر غير متاح حالياً'), findsOneWidget);
  });

  testWidgets('changing a seat to a free one', (tester) async {
    await open(tester);
    await tab(tester, 'حجوزاتي');
    await tester.tapKey('booking-b1');
    await tester.tapKey('change-seat-b1-0');
    await tester.tapOn(find.text('12').last);
    await tester.tapKey('submit-seat');
    expect(find.text('مقعد 12'), findsOneWidget);
    expect(find.text('مقعد 9'), findsNothing);
  });

  testWidgets('cancelling asks the company and warns about the money', (
    tester,
  ) async {
    await open(tester);
    await tab(tester, 'حجوزاتي');
    await tester.tapKey('booking-b1');
    await tester.tapKey('request-cancellation');
    expect(
      find.text('استرداد المبلغ غير متاح عند إلغاء حجز مؤكد'),
      findsOneWidget,
    );
    await tester.tapKey('confirm-cancellation');
    expect(find.text('طلب الإلغاء قيد المراجعة'), findsOneWidget);
    expect(find.byKey(const ValueKey('request-cancellation')), findsNothing);
    // The ticket stays valid until the company agrees.
    expect(find.byKey(const ValueKey('open-ticket')), findsOneWidget);
  });

  testWidgets('a paid booking under review can still be refunded', (
    tester,
  ) async {
    await open(tester);
    await tab(tester, 'حجوزاتي');
    await tester.tapKey('booking-b2');
    await tester.tapKey('request-cancellation');
    expect(find.textContaining('المبلغ المدفوع كاملاً'), findsOneWidget);
    expect(find.textContaining('غير متاح عند إلغاء'), findsNothing);
  });

  testWidgets('past bookings are listed apart', (tester) async {
    await open(tester);
    await tab(tester, 'حجوزاتي');
    expect(find.byKey(const ValueKey('booking-b3')), findsNothing);
    await tester.tapOn(find.text('السابقة'));
    expect(find.byKey(const ValueKey('booking-b3')), findsOneWidget);
    expect(find.text('رحلة مكتملة'), findsOneWidget);
  });

  testWidgets('registering confirms the email and continues to the booking', (
    tester,
  ) async {
    final auth = visitor();
    await open(tester, auth: auth);
    await openTrip(tester);
    await tester.tapKey('book-trip');
    await tester.tapKey('open-register');
    await tester.enter('account-name', 'سارة');
    await tester.enter('account-email', 'sara@example.com');
    await tester.enter('account-password', 'long-enough');
    await tester.enter('account-repeated', 'different');
    await tester.tapKey('submit-register');
    expect(find.text('كلمتا المرور غير متطابقتين'), findsOneWidget);
    await tester.enter('account-repeated', 'long-enough');
    await tester.tapKey('submit-register');

    await tester.enter('account-code', '999999');
    await tester.tapKey('submit-code');
    expect(find.textContaining('الرمز غير صحيح'), findsOneWidget);
    // The server has a session once the code is right.
    auth.saved = customerSession;
    await tester.enter('account-code', DemoCustomerAccounts.code);
    await tester.tapKey('submit-code');
    expect(find.text('خطوة 1 من 4'), findsOneWidget);
  });

  testWidgets('an unconfirmed account can enter its code later', (
    tester,
  ) async {
    final auth = visitor()..signInFailure = SignInFailure.emailNotConfirmed;
    await open(tester, auth: auth);
    await tab(tester, 'حسابي');
    await tester.tapKey('prompt-sign-in');
    expect(find.byKey(const ValueKey('open-confirm')), findsNothing);
    await signIn(tester);
    await tester.tapKey('open-confirm');
    auth.saved = customerSession;
    await tester.enter('account-email', 'a@example.com');
    await tester.enter('account-code', DemoCustomerAccounts.code);
    await tester.tapKey('submit-code');
    expect(find.text('معلومات الحساب'), findsOneWidget);
  });

  testWidgets('a forgotten password is replaced with a code', (tester) async {
    final auth = visitor();
    await open(tester, auth: auth);
    await tab(tester, 'حسابي');
    await tester.tapKey('prompt-sign-in');
    await tester.tapKey('open-recover');
    await tester.enter('account-email', 'a@example.com');
    await tester.tapKey('submit-recover');
    await tester.enter('account-code', DemoCustomerAccounts.code);
    await tester.tapKey('submit-recover');
    await tester.enter('account-password', 'long-enough');
    await tester.enter('account-repeated', 'long-enough');
    auth.saved = customerSession;
    await tester.tapKey('submit-recover');
    expect(find.text('معلومات الحساب'), findsOneWidget);
  });

  testWidgets('the account is edited, and signing out leads home', (
    tester,
  ) async {
    final auth = FakeAuthRepository(saved: customerSession);
    await open(tester, auth: auth);
    await tab(tester, 'حسابي');
    expect(
      find.text('تغيير البريد الإلكتروني غير متاح حالياً'),
      findsOneWidget,
    );
    await tester.enter('profile-name', 'محمد العلي');
    await tester.tapKey('save-profile');
    expect(auth.savedProfile?.name, 'محمد العلي');
    // The message about it covers the button for a moment.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tapKey('sign-out');
    expect(find.text('أهلاً بك في بُراق'), findsOneWidget);
    expect(find.byKey(const ValueKey('booking-b1')), findsNothing);
  });

  testWidgets('notifications are marked as read', (tester) async {
    await open(tester);
    await tester.tapKey('open-notifications');
    expect(find.text('جديد'), findsNWidgets(2));
    await tester.tapKey('notification-1');
    expect(find.text('جديد'), findsOneWidget);
    await tester.tapKey('mark-all-read');
    expect(find.text('جديد'), findsNothing);
  });

  testWidgets('a notification that arrives appears at once', (tester) async {
    final notifications = _LiveNotifications();
    await open(tester, notifications: notifications);
    expect(find.byTooltip('الإشعارات'), findsOneWidget);
    notifications.receive('تم تأكيد الحجز');
    await tester.pumpAndSettle();
    expect(find.byTooltip('الإشعارات، غير المقروءة: 1'), findsOneWidget);
  });

  testWidgets('failed loading can be retried', (tester) async {
    final repository = TestCustomerRepository()..isOffline = true;
    await open(tester, repository: repository);
    repository.isOffline = false;
    await tester.tapOn(find.text('إعادة المحاولة'));
    expect(find.byKey(const ValueKey('trip-t1')), findsOneWidget);
  });

  for (final (size, scale) in [
    (const Size(320, 640), 1.0),
    (const Size(390, 844), 1.0),
    (const Size(360, 740), 1.5),
  ]) {
    testWidgets('nothing overflows at ${size.width} wide, text x$scale', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester, size: size);
      await tester.tapKey('any-day');
      await tester.tapKey('search');
      await tester.tapKey('edit-search');
      await tester.tapKey('search');
      await tester.tapKey('trip-t4');
      await tester.tapKey('book-trip');
      await tester.tapOn(find.text('اختيار تلقائي'));
      await tester.tapKey('more');
      await tester.tapOn(find.text('أختار المقاعد'));
      await pickSeats(tester, ['3', '4', '5', '6', '9', '10']);
      await tester.tapKey('to-passengers');
      await tester.tapKey('to-summary');
      await tester.enter('passenger-0-nationalId', '0101');
      for (var index = 1; index < 6; index++) {
        await fill(tester, index, 'عبد الرحمن محمد خير الدين');
      }
      await tester.tapKey('to-summary');
      await tester.tapKey('to-payment');
      await tester.tapKey('pay-fails');
      await tester.tapKey('pay');
      await tester.tapKey('to-bookings');
      await tester.tapKey('booking-b1');
      await tester.tapKey('change-seat-b1-0');
      await back(tester);
      await tester.tapKey('request-cancellation');
      await back(tester);
      await back(tester);
      await tab(tester, 'تذاكري');
      await tab(tester, 'حسابي');
      await tester.tapKey('change-password');
      await back(tester);
      await tab(tester, 'الرئيسية');
      await tester.tapKey('open-notifications');
      await back(tester);
      await tab(tester, 'حسابي');
      await tester.tapKey('sign-out');
      await tab(tester, 'حسابي');
      await tester.tapKey('prompt-sign-in');
      await tester.tapKey('open-register');
      await tester.tapKey('submit-register');
      expect(textOf(tester, 'submit-register').data, 'إنشاء الحساب');
    });
  }
}
