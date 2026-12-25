import 'package:boraq_project/app/boraq_app.dart';
import 'package:boraq_project/features/buses/data/repositories/demo_buses_repository.dart';
import 'package:boraq_project/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/fake_dashboard_repository.dart';
import '../../support/fake_trips_repository.dart';
import '../../support/load_fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> pumpApp(
    WidgetTester tester, {
    Size size = const Size(1280, 1900),
    DashboardRepository? repository,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BoraqApp(
        authRepository: FakeAuthRepository(),
        tripsRepository: TestTripsRepository(),
        busesRepository: DemoBusesRepository(),
        dashboardRepository: repository ?? designRepository(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows every section of the reference design', (tester) async {
    await pumpApp(tester);

    for (final text in [
      'مرحباً، أحمد',
      'الجمعة، 25 كانون الأول 2026',
      'بيانات تجريبية',
      'إجمالي الرحلات اليوم',
      'الرحلات النشطة',
      'إجمالي الحجوزات',
      'إجمالي المسافرين',
      'الإيرادات اليوم',
      '18,450,000 ل.س',
      'المصاريف: 4,820,000 ل.س',
      'الحافلات المتاحة',
      'إحصائيات الرحلات',
      'آخر النشاطات',
      'أحدث الحجوزات',
      'الرحلات القادمة',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('sidebar sits on the right in Arabic layout', (tester) async {
    await pumpApp(tester);
    expect(tester.getCenter(find.text('المسافرون')).dx, greaterThan(1016));
  });

  testWidgets('route arrows point from origin to destination', (tester) async {
    await pumpApp(tester);
    final arrow = tester.widget<Icon>(
      find.byKey(const ValueKey('route-arrow')).first,
    );
    // Mirrored in RTL, so the forward glyph is the one drawn pointing left.
    expect(arrow.icon, Icons.arrow_forward);
  });

  testWidgets('status tab narrows the bookings table', (tester) async {
    await pumpApp(tester);
    expect(find.text('طارق العلي'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('booking-filter-cancelled')));
    await tester.pumpAndSettle();

    expect(find.text('لينا الخوري'), findsOneWidget);
    expect(find.text('طارق العلي'), findsNothing);
  });

  testWidgets('search without matches shows the empty state', (tester) async {
    await pumpApp(tester);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('لا توجد حجوزات مطابقة'), findsOneWidget);
  });

  testWidgets('period selector redraws the chart', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('آخر 7 أيام'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('آخر 30 يوماً').last);
    await tester.pumpAndSettle();
    expect(find.text('185'), findsOneWidget);
    expect(find.textContaining('1,120'), findsOneWidget);
  });

  testWidgets('failed load offers a working retry', (tester) async {
    await pumpApp(tester, repository: FlakyDashboardRepository());
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('مرحباً، أحمد'), findsOneWidget);
  });

  testWidgets('screens not built yet say so', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('السائقون'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('phone layout reaches navigation through the drawer', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(390, 844));
    expect(find.text('المسافرون'), findsNothing);
    await tester.tap(find.byTooltip('فتح القائمة'));
    await tester.pumpAndSettle();
    expect(find.text('المسافرون'), findsOneWidget);
  });

  // An overflow raises a FlutterError, which fails the test.
  for (final width in [320.0, 390.0, 768.0, 1024.0, 1280.0, 1920.0]) {
    testWidgets('lays out without overflow at ${width.toInt()}px', (
      tester,
    ) async {
      await pumpApp(tester, size: Size(width, 900));
      expect(find.text('مرحباً، أحمد'), findsOneWidget);
    });
  }
}
