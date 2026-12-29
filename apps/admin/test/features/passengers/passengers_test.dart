import 'package:boraq_project/features/bookings/data/repositories/demo_bookings_repository.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_project/features/passengers/data/repositories/supabase_passengers_repository.dart';
import 'package:boraq_project/features/passengers/domain/entities/trip_passenger.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_dashboard_repository.dart';

import 'package:boraq_test_support/fake_supabase.dart';
import 'package:boraq_test_support/load_fonts.dart';
import 'package:boraq_test_support/pump_screen.dart';

import '../../support/test_app.dart';

void main() {
  setUpAll(loadAppFonts);

  test('passengers are read by trip and seat, for one Syrian day', () async {
    Map<String, Object?> passenger(String id, String seat, bool isBoarded) => {
      'id': id,
      'full_name': id,
      'phone': '1',
      'national_id': '2',
      'seat_number': seat,
      'is_boarded': isBoarded,
    };
    final server = FakeSupabase({
      'trips': [
        {
          'id': 't',
          'number': 1,
          'origin_city': 'دمشق',
          'destination_city': 'حلب',
          'departure_time': '2026-12-27T09:00:00+00:00',
          'status': 'ongoing',
          'bookings': [
            {
              'number': 1,
              'status': 'confirmed',
              'passengers': [passenger('a', '10', true)],
            },
            {
              'number': 2,
              'status': 'pending',
              'passengers': [passenger('b', '9', false)],
            },
          ],
        },
      ],
    });
    final overview = await SupabasePassengersRepository(
      server.client,
      now: () => designDate,
    ).loadPassengers(day: DateTime(2026, 12, 27));
    expect(overview.trips.single.reference, '#TRP-1');
    expect(overview.passengers.map((it) => it.bookingReference), [
      '#BRQ-2',
      '#BRQ-1',
    ]);
    expect(overview.passengers.map((it) => it.boarding), [
      BoardingStatus.waiting,
      BoardingStatus.boarded,
    ]);
    expect(overview.passengers.first.bookingStatus, BookingStatus.pending);
    final query = server.requestTo('trips').url.queryParametersAll;
    expect(query['departure_time'], [
      'gte.2026-12-26T21:00:00.000Z',
      'lt.2026-12-27T21:00:00.000Z',
    ]);
    expect(query['bookings.status']!.single, startsWith('in.'));
  });

  testWidgets('lists the day by trip and seat, and filters', (tester) async {
    await tester.openScreen(
      testApp(bookings: DemoBookingsRepository(clock: () => designDate)),
      'المسافرون',
    );
    // Rejected bookings hold no seats, and one trip leaves tomorrow.
    expect(find.text('6 مسافرين'), findsNWidgets(2));
    expect(find.text('رحلتان'), findsOneWidget);
    expect(find.text('لينا الخوري'), findsNothing);
    expect(find.text('سعاد مراد'), findsNothing);
    double top(String name) => tester.getTopLeft(find.text(name)).dy;
    expect(top('طارق العلي'), lessThan(top('وسيم حمزة')));

    await tester.tapOn(find.text('كل الرحلات'));
    await tester.tap(find.textContaining('حمص – اللاذقية •').last);
    await tester.pumpAndSettle();
    expect(find.text('ريم السالم'), findsOneWidget);
    expect(find.text('طارق العلي'), findsNothing);
    await tester.tapKey('boarding-filter-boarded');
    expect(
      find.text('لا يوجد مسافرون مطابقون للتصفية الحالية'),
      findsOneWidget,
    );
  });

  testWidgets('another day shows its own trips', (tester) async {
    await tester.openScreen(
      testApp(bookings: DemoBookingsRepository(clock: () => designDate)),
      'المسافرون',
    );
    await tester.tapKey('passengers-day');
    await tester.tap(find.text('${designDate.day + 1}').last);
    await tester.tap(find.text('حسنًا'));
    await tester.pumpAndSettle();
    expect(find.text('سعاد مراد'), findsOneWidget);
    expect(find.text('طارق العلي'), findsNothing);
  });

  // An overflow raises a FlutterError, which fails the test.
  for (final width in [320.0, 390.0, 1280.0]) {
    testWidgets('fits at ${width.toInt()}px', (tester) async {
      await tester.openScreen(testApp(), 'المسافرون', size: Size(width, 900));
      expect(find.text('قائمة المسافرين'), findsOneWidget);
    });
  }
}
