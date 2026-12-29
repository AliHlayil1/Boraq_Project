import 'package:boraq_shared/core/time/boraq_period.dart';
import 'package:boraq_project/features/reports/data/repositories/supabase_reports_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_dashboard_repository.dart';

import 'package:boraq_test_support/fake_supabase.dart';
import 'package:boraq_test_support/load_fonts.dart';
import 'package:boraq_test_support/pump_screen.dart';

import '../../support/test_app.dart';

void main() {
  setUpAll(loadAppFonts);

  Map<String, Object?> trip(
    int number,
    String destination,
    String status, {
    required List<(String status, int passengers, String payment)> bookings,
    required int expense,
  }) => {
    'id': 't$number',
    'number': number,
    'origin_city': 'دمشق',
    'destination_city': destination,
    'departure_time': '2026-12-25T09:00:00Z',
    'status': status,
    'seats': [1, 2, 3, 4],
    'bookings': [
      for (final (status, passengers, payment) in bookings)
        {
          'status': status,
          'passengers_count': passengers,
          'payments': [
            {'amount': 10.0, 'status': 'failed'},
            {'amount': passengers * 100.0, 'status': payment},
          ],
        },
    ],
    'expenses': [
      {'amount': expense},
    ],
  };

  test(
    'revenue is what stays paid, and cancelled trips fill no seats',
    () async {
      final server = FakeSupabase({
        'trips': [
          trip(
            1,
            'حلب',
            'completed',
            bookings: [
              ('confirmed', 2, 'paid'),
              ('pending', 1, 'pending'),
              ('rejected', 1, 'refunded'),
              // Cancelled at the customer's request, without a refund.
              ('cancelled', 1, 'paid'),
            ],
            expense: 50,
          ),
          trip(
            2,
            'حلب',
            'cancelled',
            bookings: [('cancelled', 4, 'refunded')],
            expense: 20,
          ),
          trip(3, 'حمص', 'scheduled', bookings: const [], expense: 5),
        ],
      });
      final report = await SupabaseReportsRepository(
        server.client,
        now: () => designDate,
      ).loadReport(BoraqPeriod.today);
      final total = report.total;
      expect(total.revenueSyp, 300);
      expect(total.expensesSyp, 75);
      expect(total.netSyp, 225);
      expect(total.trips, 2);
      expect((total.bookings, total.passengers, total.seats), (2, 3, 8));
      expect(total.occupancyPercent, 38);

      expect(report.routes.map((it) => it.route), ['دمشق – حلب', 'دمشق – حمص']);
      expect(report.routes.first.figures.expensesSyp, 70);
      expect(report.routes.first.figures.occupancyPercent, 75);
      expect(
        server.requestTo('trips').url.queryParametersAll['departure_time'],
        ['gte.2026-12-24T21:00:00.000Z', 'lt.2026-12-25T21:00:00.000Z'],
      );
    },
  );

  testWidgets('shows totals for the chosen period', (tester) async {
    await tester.openScreen(testApp(), 'التقارير');
    expect(find.text('المسافرون (نسبة الإشغال 85%)'), findsOneWidget);
    expect(find.text('#TRP-372', findRichText: true), findsNothing);
    expect(find.textContaining('TRP-372'), findsOneWidget);
    // The cancelled trip only cost money.
    expect(find.textContaining('-150,000'), findsNWidgets(2));

    await tester.tapOn(find.text('آخر 30 يوماً'));
    await tester.tap(find.text('آخر 7 أيام').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('TRP-372'), findsNothing);

    await tester.enterText(find.byType(TextField), 'حمص');
    await tester.pumpAndSettle();
    expect(find.textContaining('TRP-391'), findsOneWidget);
    expect(find.textContaining('TRP-388'), findsNothing);
  });

  // An overflow raises a FlutterError, which fails the test.
  for (final width in [320.0, 390.0, 1280.0]) {
    testWidgets('fits at ${width.toInt()}px', (tester) async {
      await tester.openScreen(testApp(), 'التقارير', size: Size(width, 900));
      expect(find.text('أداء المسارات'), findsOneWidget);
    });
  }
}
