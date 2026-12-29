import 'package:boraq_shared/core/session/admin_session.dart';
import 'package:boraq_shared/features/auth/data/repositories/demo_auth_repository.dart';
import 'package:boraq_project/features/trips/domain/entities/trip_draft.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_test_support/fake_auth_repository.dart';

import '../../support/fake_dashboard_repository.dart';
import '../../support/fake_trips_repository.dart';

import 'package:boraq_test_support/load_fonts.dart';

import '../../support/test_app.dart';

void main() {
  setUpAll(loadAppFonts);

  late TestTripsRepository repository;
  setUp(() => repository = TestTripsRepository());

  /// Starts on the dashboard and opens trips through its add-trip button.
  Future<void> pumpTrips(
    WidgetTester tester, {
    Size size = const Size(1280, 1200),
    AdminSession session = DemoAuthRepository.session,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      testApp(
        auth: FakeAuthRepository(saved: session),
        dashboard: designRepository(),
        trips: repository,
      ),
    );
    await tester.pumpAndSettle();
    // Employees have no dashboard, and start here.
    if (session.role == AdminRole.companyAdmin) {
      await tester.tap(find.text('إضافة رحلة جديدة'));
      await tester.pumpAndSettle();
    }
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final target = find.byKey(ValueKey(key));
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String key, String option) async {
    await tapKey(tester, key);
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  Future<void> openNewTrip(WidgetTester tester) async {
    await tester.ensureVisible(find.text('جدولة رحلة جديدة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('جدولة رحلة جديدة'));
    await tester.pumpAndSettle();
  }

  Future<void> fillAssignments(WidgetTester tester) async {
    await tester.enterText(find.byKey(const ValueKey('trip-price')), '150000');
    await choose(tester, 'trip-bus', '210-د • بولمان VIP');
    await choose(tester, 'trip-driver', 'أحمد العبدالله');
    await choose(tester, 'trip-assistant', 'سامر حداد');
  }

  testWidgets('shows every section of the reference design', (tester) async {
    await pumpTrips(tester);
    for (final text in [
      'إدارة الرحلات',
      'إدارة الرحلات وجدولة المسارات الداخلية',
      'بيانات تجريبية',
      '4 رحلات',
      'رحلة واحدة',
      '75%',
      'جدول الرحلات',
      '#TRP-401',
      '38/44',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('details list the assignments, stops and expenses', (
    tester,
  ) async {
    await pumpTrips(tester);
    await tapKey(tester, 'details-#TRP-401');
    for (final text in ['سامر حداد', 'استراحة النبك • 20 دقيقة']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('الإجمالي: 0 ل.س'), findsOneWidget);

    await tapKey(tester, 'add-expense');
    expect(find.text('هذا الحقل مطلوب'), findsNWidgets(2));
    expect(find.text('أدخل مبلغاً أكبر من صفر'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('expense-type')), 'وقود');
    await tester.enterText(
      find.byKey(const ValueKey('expense-amount')),
      '250000',
    );
    await tester.enterText(
      find.byKey(const ValueKey('expense-description')),
      'تعبئة ديزل',
    );
    await tapKey(tester, 'add-expense');
    expect(find.text('الإجمالي: 250,000 ل.س'), findsOneWidget);
    expect(find.text('وقود • 2026/12/25'), findsOneWidget);
    // Ready for the next expense, without old text or errors.
    expect(find.text('هذا الحقل مطلوب'), findsNothing);
  });

  testWidgets('status tab and city menu narrow the table', (tester) async {
    await pumpTrips(tester);
    await tapKey(tester, 'trip-filter-cancelled');
    expect(find.text('#TRP-401'), findsNothing);
    expect(find.text('#TRP-396'), findsOneWidget);

    await tester.tap(find.text('كل المحافظات'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'إدلب'));
    await tester.pumpAndSettle();
    expect(find.text('لا توجد رحلات مطابقة للتصفية الحالية'), findsOneWidget);
  });

  testWidgets('schedules a trip that survives leaving the screen', (
    tester,
  ) async {
    await pumpTrips(tester);
    await openNewTrip(tester);
    await fillAssignments(tester);
    await tapKey(tester, 'submit-trip');

    expect(find.byType(Dialog), findsNothing);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('#TRP-406'), findsOneWidget);
    expect(find.text('5 رحلات'), findsOneWidget);

    await tester.tap(find.text('لوحة التحكم'));
    await tester.pumpAndSettle();
    expect(find.text('مرحباً، أحمد'), findsOneWidget);
    await tester.tap(find.text('الرحلات'));
    await tester.pumpAndSettle();
    expect(find.text('#TRP-406'), findsOneWidget);
  });

  testWidgets('refuses an incomplete or contradictory trip', (tester) async {
    await pumpTrips(tester);
    await openNewTrip(tester);
    await choose(tester, 'trip-destination', 'دمشق');
    await tapKey(tester, 'submit-trip');

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text('هذا الحقل مطلوب'), findsNWidgets(3));
    expect(find.text('اختر مدينة مختلفة عن مدينة الانطلاق'), findsOneWidget);
    expect(find.text('أدخل سعراً أكبر من صفر'), findsOneWidget);
  });

  testWidgets('refuses a departure that has passed', (tester) async {
    await pumpTrips(tester);
    await openNewTrip(tester);
    await fillAssignments(tester);
    await tester.tap(find.text('18:30'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(
      find
          .descendant(
            of: find.byType(TimePickerDialog),
            matching: find.byType(TextField),
          )
          .first,
      '9',
    );
    await tester.tap(find.text('حسنًا'));
    await tester.pumpAndSettle();
    await tapKey(tester, 'submit-trip');
    expect(find.text('اختر موعداً لم يمضِ بعد'), findsOneWidget);
  });

  testWidgets('a failed save keeps the form open for another try', (
    tester,
  ) async {
    repository.failsToSave = true;
    await pumpTrips(tester);
    await openNewTrip(tester);
    await fillAssignments(tester);
    await tapKey(tester, 'submit-trip');
    expect(
      find.text('تعذّر حفظ التغييرات، يرجى المحاولة مجدداً'),
      findsOneWidget,
    );

    repository.failsToSave = false;
    await tapKey(tester, 'submit-trip');
    expect(find.text('#TRP-406'), findsOneWidget);
  });

  testWidgets('a refused save says why', (tester) async {
    repository.refusal = TripRefusal.driverUnavailable;
    await pumpTrips(tester);
    await openNewTrip(tester);
    await fillAssignments(tester);
    await tapKey(tester, 'submit-trip');
    expect(find.text('السائق المختار لم يعد متاحاً'), findsOneWidget);
  });

  testWidgets('employees only look at trips', (tester) async {
    await pumpTrips(tester, session: staffSession(AdminRole.employee));
    expect(find.text('جدولة رحلة جديدة'), findsNothing);
    expect(find.byKey(const ValueKey('edit-#TRP-401')), findsNothing);
    await tapKey(tester, 'details-#TRP-401');
    expect(find.text('استراحة النبك • 20 دقيقة'), findsOneWidget);
    expect(find.text('مصاريف الرحلة'), findsNothing);
    expect(find.byKey(const ValueKey('add-expense')), findsNothing);
  });

  testWidgets('from a past day, a new trip is proposed for the future', (
    tester,
  ) async {
    await pumpTrips(tester);
    await tapKey(tester, 'trips-day');
    await tester.tap(find.text('20'));
    await tester.tap(find.text('حسنًا'));
    await tester.pumpAndSettle();
    await openNewTrip(tester);
    expect(find.text('2026/12/25'), findsNWidgets(2));
  });

  testWidgets('editing locks bus and driver but saves the price', (
    tester,
  ) async {
    await pumpTrips(tester);
    await tapKey(tester, 'edit-#TRP-401');

    await tapKey(tester, 'trip-bus');
    expect(find.text('210-د • بولمان VIP'), findsNothing);
    await tapKey(tester, 'trip-destination'); // Seats are already booked.
    expect(find.text('طرطوس'), findsOneWidget); // Only in the table behind.

    await tester.enterText(find.byKey(const ValueKey('trip-price')), '175000');
    await tapKey(tester, 'submit-trip');
    expect(find.text('175,000 ل.س'), findsOneWidget);
  });

  testWidgets('rest stops are validated, saved and removable', (tester) async {
    await pumpTrips(tester);
    await tapKey(tester, 'edit-#TRP-401');
    expect(find.text('استراحة النبك'), findsOneWidget);

    await tapKey(tester, 'add-rest-stop');
    await tapKey(tester, 'submit-trip');
    expect(find.text('أدخل اسم المحطة'), findsOneWidget);
    expect(find.text('أدخل المدة'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('rest-stop-name-1')),
      'استراحة حمص',
    );
    await tester.enterText(
      find.byKey(const ValueKey('rest-stop-minutes-1')),
      '١٥',
    );
    await tapKey(tester, 'remove-rest-stop-0');
    await tapKey(tester, 'submit-trip');
    expect(find.byType(Dialog), findsNothing);

    await tapKey(tester, 'edit-#TRP-401');
    expect(find.text('استراحة النبك'), findsNothing);
    expect(find.text('استراحة حمص'), findsOneWidget);
    expect(find.text('15'), findsOneWidget);
  });

  testWidgets('cancelling a trip asks first', (tester) async {
    await pumpTrips(tester);
    expect(find.text('ملغاة'), findsNWidgets(2)); // Tab and one trip.
    await tapKey(tester, 'edit-#TRP-402');
    await tapKey(tester, 'cancel-trip');
    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cancel-trip')), findsOneWidget);

    await tapKey(tester, 'cancel-trip');
    await tapKey(tester, 'confirm-cancel-trip');
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('ملغاة'), findsNWidgets(3));
  });

  testWidgets('trips that already left or were cancelled are not editable', (
    tester,
  ) async {
    await pumpTrips(tester);
    for (final (reference, isEditable) in [
      ('#TRP-401', true),
      ('#TRP-398', false),
      ('#TRP-396', false),
    ]) {
      final button = tester.widget<IconButton>(
        find.descendant(
          of: find.byKey(ValueKey('edit-$reference')),
          matching: find.byType(IconButton),
        ),
      );
      expect(button.onPressed != null, isEditable, reason: reference);
    }
  });

  testWidgets('the date opens one day, and every day can be shown again', (
    tester,
  ) async {
    await pumpTrips(tester);
    await tapKey(tester, 'trips-day');
    await tester.tap(find.text('27'));
    await tester.tap(find.text('حسنًا'));
    await tester.pumpAndSettle();
    expect(find.textContaining('الأحد، 27 كانون الأول 2026'), findsOneWidget);
    expect(find.text('#TRP-401'), findsNothing);

    await tapKey(tester, 'trips-all-days');
    expect(find.textContaining('كل الأيام'), findsOneWidget);
    expect(find.text('#TRP-401'), findsOneWidget);
  });

  testWidgets('failed load offers a working retry', (tester) async {
    repository.failsToLoad = true;
    await pumpTrips(tester);
    repository.failsToLoad = false;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('#TRP-401'), findsOneWidget);
  });

  // An overflow raises a FlutterError, which fails the test.
  for (final width in [320.0, 390.0, 768.0, 1024.0, 1280.0, 1920.0]) {
    testWidgets('screen and form fit at ${width.toInt()}px', (tester) async {
      await pumpTrips(tester, size: Size(width, 900));
      expect(find.text('#TRP-401'), findsOneWidget);
      await tapKey(tester, 'details-#TRP-401');
      await tapKey(tester, 'add-expense');
      await tapKey(tester, 'close-dialog');
      await openNewTrip(tester);
      await tapKey(tester, 'add-rest-stop');
      await tapKey(tester, 'submit-trip');
      expect(find.text('هذا الحقل مطلوب'), findsNWidgets(3));
    });
  }
}
