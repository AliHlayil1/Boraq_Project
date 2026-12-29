import 'package:boraq_shared/core/session/admin_session.dart';
import 'package:boraq_shared/core/time/boraq_period.dart';
import 'package:boraq_shared/features/auth/data/repositories/demo_auth_repository.dart';
import 'package:boraq_project/features/bookings/data/repositories/demo_bookings_repository.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking_draft.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_test_support/fake_auth_repository.dart';
import 'package:boraq_test_support/load_fonts.dart';
import 'package:boraq_test_support/pump_screen.dart';

import '../../support/test_app.dart';

class _TestBookings extends DemoBookingsRepository {
  var failsToLoad = false;
  var isEmpty = false;
  BookingRefusal? refusal;
  final periods = <BoraqPeriod>[];

  @override
  Future<BookingsOverview> loadBookings(BoraqPeriod period) async {
    periods.add(period);
    if (failsToLoad) throw StateError('offline');
    if (isEmpty) {
      return BookingsOverview(
        generatedAt: DateTime(2026),
        isDemo: false,
        bookings: const [],
      );
    }
    return super.loadBookings(period);
  }

  @override
  Future<void> createBooking(BookingDraft draft) async {
    if (refusal case final refusal?) throw BookingRefusedException(refusal);
    return super.createBooking(draft);
  }

  @override
  Future<void> confirmBooking(String bookingId) async {
    if (refusal case final refusal?) throw BookingRefusedException(refusal);
    return super.confirmBooking(bookingId);
  }
}

void main() {
  setUpAll(loadAppFonts);

  late _TestBookings repository;
  setUp(() => repository = _TestBookings());

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(1280, 1400),
    AdminSession session = DemoAuthRepository.session,
  }) => tester.openScreen(
    testApp(
      auth: FakeAuthRepository(saved: session),
      bookings: repository,
    ),
    'الحجوزات',
    size: size,
  );

  Future<void> fillPassenger(WidgetTester tester, int index) async {
    await tester.enter('passenger-name-$index', 'مسافر $index');
    await tester.enter('passenger-phone-$index', '0933');
    await tester.enter('passenger-id-$index', '0101');
  }

  testWidgets('lists bookings, the ones to review first', (tester) async {
    await open(tester);
    expect(find.text('5 حجوزات'), findsOneWidget);
    expect(find.text('طلب إلغاء'), findsOneWidget);
    double top(String name) => tester.getTopLeft(find.text(name)).dy;
    expect(top('وسيم حمزة'), lessThan(top('طارق العلي')));
    expect(top('ريم السالم'), lessThan(top('طارق العلي')));
  });

  testWidgets('status, method, search and period narrow the list', (
    tester,
  ) async {
    await open(tester);
    await tester.tapKey('booking-filter-rejected');
    expect(find.text('لينا الخوري'), findsOneWidget);
    expect(find.text('طارق العلي'), findsNothing);
    await tester.tapKey('booking-filter-all');
    await tester.tapOn(find.text('كل طرق الدفع'));
    await tester.tap(find.text('نقدي').last);
    await tester.pumpAndSettle();
    expect(find.text('طارق العلي'), findsOneWidget);
    expect(find.text('ريم السالم'), findsNothing);
    await tester.enterText(find.byType(TextField), '9999');
    await tester.pumpAndSettle();
    expect(find.text('لا توجد حجوزات مطابقة للتصفية الحالية'), findsOneWidget);

    await tester.tapOn(find.text('آخر 30 يوماً'));
    await tester.tap(find.text('آخر 7 أيام'));
    await tester.pumpAndSettle();
    expect(repository.periods, [BoraqPeriod.last30Days, BoraqPeriod.last7Days]);
  });

  testWidgets('a paid booking is confirmed and gets its ticket', (
    tester,
  ) async {
    await open(tester);
    await tester.tapKey('details-#BRQ-9420');
    expect(find.byKey(const ValueKey('booking-ticket')), findsNothing);
    await tester.tapKey('confirm-booking');
    expect(inDialog('مؤكد'), findsOneWidget);
    expect(find.byKey(const ValueKey('booking-ticket')), findsOneWidget);
    expect(find.byKey(const ValueKey('reject-booking')), findsNothing);
  });

  testWidgets('a rejection needs a reason and refunds', (tester) async {
    await open(tester);
    await tester.tapKey('details-#BRQ-9420');
    await tester.tapKey('reject-booking');
    expect(inDialog('يُعاد المبلغ كاملاً'), findsOneWidget);
    await tester.tapKey('submit-rejection');
    expect(find.text('هذا الحقل مطلوب'), findsOneWidget);
    await tester.enter('rejection-reason', 'بيانات ناقصة');
    await tester.tapKey('submit-rejection');
    expect(inDialog('سبب الرفض: بيانات ناقصة'), findsOneWidget);
    expect(inDialog('مُسترد'), findsOneWidget);
    expect(inDialog('بلا مقعد'), findsOneWidget);
  });

  testWidgets('a cancellation request is approved or declined', (tester) async {
    await open(tester);
    await tester.tapKey('details-#BRQ-9419');
    expect(inDialog('دون إعادة المبلغ'), findsOneWidget);
    await tester.tapKey('decline-cancellation');
    expect(inDialog('طلب العميل إلغاء الحجز'), findsNothing);
    expect(inDialog('مؤكد'), findsOneWidget);
  });

  testWidgets('an approved cancellation frees the seats', (tester) async {
    await open(tester);
    await tester.tapKey('details-#BRQ-9419');
    await tester.tapKey('approve-cancellation');
    expect(inDialog('ملغى'), findsOneWidget);
    expect(inDialog('بلا مقعد'), findsNWidgets(2));
  });

  testWidgets('an office booking is paid through the mock provider', (
    tester,
  ) async {
    await open(tester);
    await tester.tapKey('details-#BRQ-9418');
    expect(find.byKey(const ValueKey('confirm-booking')), findsNothing);
    await tester.tapKey('payment-fails');
    expect(inDialog('لم يكتمل'), findsOneWidget);
    await tester.tapKey('payment-succeeds');
    expect(inDialog('مؤكد'), findsOneWidget);
    expect(inDialog('مدفوع'), findsOneWidget);
  });

  testWidgets('a passenger of an office booking gets another seat', (
    tester,
  ) async {
    await open(tester);
    await tester.tapKey('details-#BRQ-9421');
    await tester.tapKey('change-seat-passenger-9421-0');
    // Seat 13 belongs to another passenger, so tapping it does nothing.
    await tester.tapKey('place-4-1');
    expect(inDialog('المقعد الجديد'), findsNothing);
    await tester.tapKey('place-1-1');
    expect(inDialog('المقعد الجديد: 1'), findsOneWidget);
    await tester.tapKey('submit-seat');
    expect(inDialog('المقعد 1'), findsWidgets);
    expect(inDialog('المقعد 12'), findsNothing);
  });

  testWidgets('books a chosen and an automatic seat for cash', (tester) async {
    await open(tester);
    await tester.tapKey('booking-filter-rejected');
    await tester.tapKey('add-booking');
    await tester.tapKey('submit-booking');
    // The trip and the three passenger fields.
    expect(find.text('هذا الحقل مطلوب'), findsNWidgets(4));

    await tester.choose('booking-trip', 'دمشق – حلب');
    await tester.tapKey('add-passenger');
    await fillPassenger(tester, 0);
    await fillPassenger(tester, 1);
    await tester.tapKey('place-1-2');
    expect(inDialog('المسافر 1 • المقعد 2'), findsOneWidget);
    expect(inDialog('المسافر 2 • مقعد تلقائي'), findsOneWidget);
    expect(inDialog('300,000'), findsOneWidget);
    await tester.tapKey('submit-booking');

    expect(find.byType(Dialog), findsNothing);
    expect(find.text('6 حجوزات'), findsOneWidget);
    expect(find.text('1، 2'), findsOneWidget);
  });

  testWidgets('a seat taken meanwhile keeps the form open', (tester) async {
    await open(tester);
    await tester.tapKey('add-booking');
    await tester.choose('booking-trip', 'دمشق – حلب');
    await fillPassenger(tester, 0);
    repository.refusal = BookingRefusal.seatTaken;
    await tester.tapKey('submit-booking');
    expect(inDialog('لم يعد متاحاً'), findsOneWidget);
    repository.refusal = null;
    await tester.tapKey('submit-booking');
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('a refused decision is explained', (tester) async {
    await open(tester);
    await tester.tapKey('details-#BRQ-9420');
    repository.refusal = BookingRefusal.bookingChanged;
    await tester.tapKey('confirm-booking');
    expect(inDialog('تغيّرت حالة الحجز'), findsOneWidget);
  });

  testWidgets('employees book but do not review', (tester) async {
    await open(tester, session: staffSession(AdminRole.employee));
    expect(find.byKey(const ValueKey('add-booking')), findsOneWidget);
    for (final reference in ['#BRQ-9420', '#BRQ-9419']) {
      await tester.tapKey('details-$reference');
      for (final key in [
        'confirm-booking',
        'reject-booking',
        'approve-cancellation',
        'decline-cancellation',
      ]) {
        expect(find.byKey(ValueKey(key)), findsNothing, reason: key);
      }
      await tester.tapKey('close-dialog');
    }
  });

  testWidgets('no bookings yet, and a failed load, are told apart', (
    tester,
  ) async {
    repository.failsToLoad = true;
    await open(tester);
    repository
      ..failsToLoad = false
      ..isEmpty = true;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('لا توجد حجوزات في هذه الفترة'), findsOneWidget);
  });

  // An overflow raises a FlutterError, which fails the test.
  for (final width in [320.0, 390.0, 768.0, 1280.0, 1920.0]) {
    testWidgets('screen and dialogs fit at ${width.toInt()}px', (tester) async {
      await open(tester, size: Size(width, 900));
      for (final number in [9421, 9420, 9419, 9418]) {
        await tester.tapKey('details-#BRQ-$number');
        await tester.tapKey('close-dialog');
      }
      await tester.tapKey('add-booking');
      await tester.choose('booking-trip', 'دمشق – حلب');
      await tester.tapKey('add-passenger');
      await tester.tapKey('submit-booking');
      expect(find.text('هذا الحقل مطلوب'), findsNWidgets(6));
    });
  }
}
