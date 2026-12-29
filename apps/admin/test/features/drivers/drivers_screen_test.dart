import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/session/admin_session.dart';
import 'package:boraq_shared/features/auth/data/repositories/demo_auth_repository.dart';
import 'package:boraq_project/features/drivers/data/repositories/demo_drivers_repository.dart';
import 'package:boraq_project/features/drivers/domain/entities/driver.dart';
import 'package:boraq_project/features/drivers/domain/entities/driver_draft.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_test_support/fake_auth_repository.dart';
import 'package:boraq_test_support/load_fonts.dart';

import '../../support/test_app.dart';

class _TestDrivers extends DemoDriversRepository {
  var failsToLoad = false;
  var isEmpty = false;
  Object? saveError;

  @override
  Future<DriverRoster> loadDrivers() async {
    if (failsToLoad) throw StateError('offline');
    if (isEmpty) return const DriverRoster(drivers: [], isDemo: false);
    return super.loadDrivers();
  }

  @override
  Future<void> addDriver(DriverDraft draft) async {
    if (saveError case final error?) throw error;
    return super.addDriver(draft);
  }
}

void main() {
  setUpAll(loadAppFonts);

  late _TestDrivers repository;
  setUp(() => repository = _TestDrivers());

  Future<void> pumpDrivers(
    WidgetTester tester, {
    Size size = const Size(1280, 1400),
    AdminSession session = DemoAuthRepository.session,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      testApp(
        auth: FakeAuthRepository(saved: session),
        drivers: repository,
      ),
    );
    await tester.pumpAndSettle();
    if (size.width < 1024) {
      await tester.tap(find.byTooltip('فتح القائمة'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('السائقون'));
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final target = find.byKey(ValueKey(key));
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> toggleActive(WidgetTester tester) async {
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String key, String text) async {
    await tester.enterText(find.byKey(ValueKey(key)), text);
    await tester.pumpAndSettle();
  }

  testWidgets('lists the drivers with their totals', (tester) async {
    await pumpDrivers(tester);
    for (final text in [
      'سائقو الشركة',
      '7 سائقين',
      '5 سائقين',
      'خالد المحمد',
      BoraqFormat.ltr('0932 114 509'),
      BoraqFormat.ltr('40218'),
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('سائق واحد'), findsNWidgets(2));
    expect(find.text('غير مسجل'), findsNWidgets(3));
  });

  testWidgets('status tabs and search narrow the table', (tester) async {
    await pumpDrivers(tester);
    await tapKey(tester, 'driver-filter-inactive');
    expect(find.text('نبيل الخطيب'), findsOneWidget);
    expect(find.text('ماهر الصباغ'), findsNothing);
    await tester.enterText(find.byType(TextField), '0944');
    await tester.pumpAndSettle();
    expect(find.text('لا يوجد سائقون مطابقون للتصفية الحالية'), findsOneWidget);
    await tapKey(tester, 'driver-filter-all');
    expect(find.text('ماهر الصباغ'), findsOneWidget);
    expect(find.text('نبيل الخطيب'), findsNothing);
  });

  testWidgets('a driver needs a name and phone, but no license', (
    tester,
  ) async {
    await pumpDrivers(tester);
    await tapKey(tester, 'driver-filter-inactive');
    await tapKey(tester, 'add-driver');
    expect(find.byType(Switch), findsNothing);
    await enter(tester, 'driver-name', '   ');
    await tapKey(tester, 'submit-driver');
    expect(find.text('هذا الحقل مطلوب'), findsNWidgets(2));

    await enter(tester, 'driver-name', 'سامر');
    await enter(tester, 'driver-phone', '0999');
    await tapKey(tester, 'submit-driver');
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('تمت إضافة السائق'), findsOneWidget);
    expect(find.text('سامر'), findsOneWidget);
    expect(find.text('8 سائقين'), findsOneWidget);
  });

  testWidgets('a driver can be edited, deactivated and activated again', (
    tester,
  ) async {
    await pumpDrivers(tester);
    await tapKey(tester, 'edit-driver-2');
    await enter(tester, 'driver-phone', '0911');
    await enter(tester, 'driver-license', '');
    await toggleActive(tester);
    await tapKey(tester, 'submit-driver');
    expect(find.text('سائقان'), findsOneWidget);

    await tapKey(tester, 'details-driver-2');
    final dialog = find.byType(Dialog);
    for (final text in [
      'متوقف',
      BoraqFormat.ltr('0911'),
      'غير مسجل',
      'لا تُسند إليه',
    ]) {
      expect(
        find.descendant(of: dialog, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
    await tapKey(tester, 'close-dialog');

    await tapKey(tester, 'edit-driver-2');
    await toggleActive(tester);
    await tapKey(tester, 'submit-driver');
    expect(find.text('5 سائقين'), findsOneWidget);
  });

  testWidgets('a failed save keeps the form open and says why', (tester) async {
    await pumpDrivers(tester);
    await tapKey(tester, 'add-driver');
    await enter(tester, 'driver-name', 'سامر');
    await enter(tester, 'driver-phone', '0999');
    repository.saveError = const DriverChangeNotAllowedException();
    await tapKey(tester, 'submit-driver');
    expect(find.text('لا يملك حسابك صلاحية تنفيذ هذا التغيير'), findsOneWidget);
    repository.saveError = StateError('offline');
    await tapKey(tester, 'submit-driver');
    expect(
      find.text('تعذّر حفظ بيانات السائق، يرجى المحاولة مجدداً'),
      findsOneWidget,
    );
    repository.saveError = null;
    await tapKey(tester, 'submit-driver');
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('employees only look at drivers', (tester) async {
    await pumpDrivers(tester, session: staffSession(AdminRole.employee));
    expect(find.byKey(const ValueKey('add-driver')), findsNothing);
    expect(find.byKey(const ValueKey('edit-driver-1')), findsNothing);
    await tapKey(tester, 'details-driver-1');
    expect(find.text('رقم رخصة القيادة'), findsOneWidget);
  });

  testWidgets('no drivers yet, and a failed load, are told apart', (
    tester,
  ) async {
    repository.failsToLoad = true;
    await pumpDrivers(tester);
    repository
      ..failsToLoad = false
      ..isEmpty = true;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('لا يوجد سائقون بعد'), findsOneWidget);
  });

  // An overflow raises a FlutterError, which fails the test.
  for (final width in [320.0, 390.0, 768.0, 1280.0, 1920.0]) {
    testWidgets('screen and form fit at ${width.toInt()}px', (tester) async {
      await pumpDrivers(tester, size: Size(width, 900));
      await tapKey(tester, 'details-driver-1');
      await tapKey(tester, 'close-dialog');
      await tapKey(tester, 'edit-driver-1');
      await enter(tester, 'driver-name', '');
      await enter(tester, 'driver-phone', '');
      await tapKey(tester, 'submit-driver');
      expect(find.text('هذا الحقل مطلوب'), findsNWidgets(2));
    });
  }
}
