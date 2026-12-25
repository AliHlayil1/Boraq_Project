import 'package:boraq_project/app/boraq_app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_dashboard_repository.dart';
import '../../support/fake_trips_repository.dart';
import '../../support/load_fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  late TestTripsRepository repository;
  setUp(() => repository = TestTripsRepository());

  /// Starts on the dashboard and opens trips through its add-trip button.
  Future<void> pumpTrips(
    WidgetTester tester, {
    Size size = const Size(1280, 1200),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BoraqApp(
        dashboardRepository: designRepository(),
        tripsRepository: repository,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة رحلة جديدة'));
    await tester.pumpAndSettle();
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
    await tester.tap(find.text('جدولة رحلة جديدة'));
    await tester.pumpAndSettle();
  }

  Future<void> fillAssignments(WidgetTester tester) async {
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
      '42 رحلة',
      '14 رحلة',
      '8 مسارات',
      '84%',
      'جدول الرحلات اليومية',
      '#TRP-401',
      'بولمان VIP • 355 كم',
      '38/44',
      'المسارات الداخلية المعتمدة',
      '330 كم • 4:15 س',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('status tab and city menu narrow the table', (tester) async {
    await pumpTrips(tester);
    await tapKey(tester, 'trip-filter-onTime');
    expect(find.text('#TRP-401'), findsNothing);
    expect(find.text('#TRP-402'), findsOneWidget);

    await tester.tap(find.text('كل المحافظات'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'حلب'));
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
    expect(find.text('43 رحلة'), findsOneWidget);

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
    await tester.enterText(find.byKey(const ValueKey('trip-price')), '');
    await tapKey(tester, 'submit-trip');

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text('هذا الحقل مطلوب'), findsNWidgets(3));
    expect(find.text('اختر مدينة مختلفة عن مدينة الانطلاق'), findsOneWidget);
    expect(find.text('أدخل سعراً أكبر من صفر'), findsOneWidget);
  });

  testWidgets('choosing an approved route proposes its price and arrival', (
    tester,
  ) async {
    await pumpTrips(tester);
    await openNewTrip(tester);
    expect(find.text('23:00'), findsOneWidget);
    await choose(tester, 'trip-destination', 'اللاذقية');
    expect(find.text('140,000'), findsOneWidget);
    expect(find.text('22:45'), findsOneWidget);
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

  testWidgets('editing locks bus and driver but saves the price', (
    tester,
  ) async {
    await pumpTrips(tester);
    await tapKey(tester, 'edit-#TRP-401');

    await tapKey(tester, 'trip-bus');
    expect(find.text('210-د • بولمان VIP'), findsNothing);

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
        find.byKey(ValueKey('edit-$reference')),
      );
      expect(button.onPressed != null, isEditable, reason: reference);
    }
  });

  testWidgets('the date opens another day', (tester) async {
    await pumpTrips(tester);
    await tapKey(tester, 'trips-day');
    await tester.tap(find.text('27'));
    await tester.tap(find.text('حسنًا'));
    await tester.pumpAndSettle();
    expect(find.textContaining('الأحد، 27 كانون الأول 2026'), findsOneWidget);
    expect(find.text('#TRP-401'), findsNothing);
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
      await openNewTrip(tester);
      await tapKey(tester, 'add-rest-stop');
      await tapKey(tester, 'submit-trip');
      expect(find.text('هذا الحقل مطلوب'), findsNWidgets(3));
    });
  }
}
