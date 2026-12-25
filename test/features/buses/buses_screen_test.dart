import 'package:boraq_project/app/boraq_app.dart';
import 'package:boraq_project/core/session/admin_session.dart';
import 'package:boraq_project/features/auth/data/repositories/demo_auth_repository.dart';
import 'package:boraq_project/features/buses/data/repositories/demo_buses_repository.dart';
import 'package:boraq_project/features/buses/domain/entities/bus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/fake_trips_repository.dart';
import '../../support/load_fonts.dart';

class _TestBuses extends DemoBusesRepository {
  var failsToLoad = false;
  var isEmpty = false;

  @override
  Future<BusFleet> loadBuses() async {
    if (failsToLoad) throw StateError('offline');
    if (isEmpty) return const BusFleet(buses: [], isDemo: false);
    return super.loadBuses();
  }
}

void main() {
  setUpAll(loadAppFonts);

  late _TestBuses repository;
  setUp(() => repository = _TestBuses());

  Future<void> pumpBuses(
    WidgetTester tester, {
    Size size = const Size(1280, 1400),
    AdminSession session = DemoAuthRepository.session,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BoraqApp(
        authRepository: FakeAuthRepository(saved: session),
        tripsRepository: TestTripsRepository(),
        busesRepository: repository,
      ),
    );
    await tester.pumpAndSettle();
    if (size.width < 1024) {
      await tester.tap(find.byTooltip('فتح القائمة'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('الحافلات'));
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final target = find.byKey(ValueKey(key));
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String key, String text) async {
    await tester.enterText(find.byKey(ValueKey(key)), text);
    await tester.pumpAndSettle();
  }

  testWidgets('lists the fleet with its totals', (tester) async {
    await pumpBuses(tester);
    for (final text in [
      'إدارة الحافلات والأسطول',
      '5 حافلات',
      '3 حافلات',
      '204-د',
      '24 مقعداً',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('حافلة واحدة'), findsNWidgets(2));
  });

  testWidgets('status tabs and search narrow the table', (tester) async {
    await pumpBuses(tester);
    await tapKey(tester, 'bus-filter-inactive');
    expect(find.text('512-ح'), findsOneWidget);
    expect(find.text('204-د'), findsNothing);
    await tester.enterText(find.byType(TextField), 'ترافيغو');
    await tester.pumpAndSettle();
    expect(find.text('لا توجد حافلات مطابقة للتصفية الحالية'), findsOneWidget);
    await tapKey(tester, 'bus-filter-all');
    expect(find.text('402-د'), findsOneWidget);
  });

  testWidgets('adds a bus with its own layout', (tester) async {
    await pumpBuses(tester);
    await tapKey(tester, 'bus-filter-inactive');
    await tapKey(tester, 'add-bus');
    await tapKey(tester, 'submit-bus');
    expect(find.text('هذا الحقل مطلوب'), findsNWidgets(2));

    await enter(tester, 'bus-name', 'فولفو');
    await enter(tester, 'bus-plate', '777');
    await tapKey(tester, 'template-twoOne');
    expect(find.text('السعة: 33 مقعداً'), findsOneWidget);
    await tapKey(tester, 'fewer-rows');
    await tapKey(tester, 'place-10-3'); // A seat in the aisle at the back.
    expect(find.text('السعة: 31 مقعداً'), findsOneWidget);
    await tapKey(tester, 'submit-bus');

    expect(find.byType(Dialog), findsNothing);
    expect(find.text('777'), findsOneWidget);
    expect(find.text('31 مقعداً'), findsOneWidget);
    expect(find.text('6 حافلات'), findsOneWidget);
  });

  testWidgets('a bus needs at least one seat', (tester) async {
    await pumpBuses(tester);
    await tapKey(tester, 'add-bus');
    await enter(tester, 'bus-name', 'فولفو');
    await enter(tester, 'bus-plate', '777');
    await tapKey(tester, 'template-vip');
    for (var i = 0; i < 10; i++) {
      await tapKey(tester, 'fewer-rows');
    }
    await tapKey(tester, 'place-1-1');
    await tapKey(tester, 'place-1-3');
    await tapKey(tester, 'submit-bus');
    expect(find.text('أضف مقعداً واحداً على الأقل'), findsOneWidget);
  });

  testWidgets('seat numbers can match the ones in the bus', (tester) async {
    await pumpBuses(tester);
    await tapKey(tester, 'edit-204-د');
    await tapKey(tester, 'seat-tool-numbers');
    await tapKey(tester, 'place-1-1');
    await enter(tester, 'seat-number', '2');
    await tapKey(tester, 'submit-seat-number');
    expect(find.text('هذا الرقم مستخدم لمقعد آخر'), findsOneWidget);
    await enter(tester, 'seat-number', 'A1');
    await tapKey(tester, 'submit-seat-number');
    await tapKey(tester, 'submit-bus');

    await tapKey(tester, 'details-204-د');
    expect(find.text('A1'), findsOneWidget);
  });

  testWidgets('a bus can be deactivated, but not take a used plate', (
    tester,
  ) async {
    await pumpBuses(tester);
    await tapKey(tester, 'edit-204-د');
    await enter(tester, 'bus-plate', '118-ح');
    await tapKey(tester, 'submit-bus');
    expect(find.text('توجد حافلة أخرى برقم اللوحة نفسه'), findsOneWidget);
    await enter(tester, 'bus-plate', '204-د');
    await tapKey(tester, 'bus-active');
    await tapKey(tester, 'submit-bus');
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('حافلتان'), findsNWidgets(2));
  });

  testWidgets('employees only look at buses', (tester) async {
    await pumpBuses(tester, session: staffSession(AdminRole.employee));
    expect(find.byKey(const ValueKey('add-bus')), findsNothing);
    expect(find.byKey(const ValueKey('edit-204-د')), findsNothing);
    await tapKey(tester, 'details-204-د');
    expect(find.text('مقدمة الحافلة'), findsOneWidget);
  });

  testWidgets('no buses yet, and a failed load, are told apart', (
    tester,
  ) async {
    repository.failsToLoad = true;
    await pumpBuses(tester);
    repository
      ..failsToLoad = false
      ..isEmpty = true;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('لا توجد حافلات بعد'), findsOneWidget);
  });

  // An overflow raises a FlutterError, which fails the test.
  for (final width in [320.0, 768.0, 1024.0, 1920.0]) {
    testWidgets('screen and editor fit at ${width.toInt()}px', (tester) async {
      await pumpBuses(tester, size: Size(width, 900));
      await tapKey(tester, 'details-204-د');
      await tapKey(tester, 'close-dialog');
      await tapKey(tester, 'add-bus');
      await tapKey(tester, 'more-columns');
      await tapKey(tester, 'place-1-6');
      expect(find.text('السعة: 45 مقعداً'), findsOneWidget);
      await tapKey(tester, 'submit-bus');
      expect(find.text('هذا الحقل مطلوب'), findsNWidgets(2));
    });
  }
}
