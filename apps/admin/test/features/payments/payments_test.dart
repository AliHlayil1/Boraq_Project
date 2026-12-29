import 'package:boraq_shared/core/time/boraq_period.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_project/features/payments/data/repositories/supabase_payments_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_test_support/fake_supabase.dart';
import 'package:boraq_test_support/load_fonts.dart';
import 'package:boraq_test_support/pump_screen.dart';

import '../../support/test_app.dart';

void main() {
  setUpAll(loadAppFonts);

  test('payments are read with their booking', () async {
    final server = FakeSupabase({
      'payments': [
        {
          'id': 'abc-1',
          'method': 'cash',
          'amount': 150000.0,
          'status': 'refunded',
          'created_at': '2026-12-26T08:00:00+00:00',
          'updated_at': '2026-12-26T09:00:00+00:00',
          'booking': {
            'number': 7,
            'trip': {
              'id': 't',
              'number': 1,
              'origin_city': 'دمشق',
              'destination_city': 'حلب',
              'departure_time': '2026-12-27T09:00:00+00:00',
              'status': 'cancelled',
            },
            'passengers': [
              {
                'id': 'p',
                'full_name': 'طارق',
                'phone': '1',
                'national_id': '1',
                'seat_number': null,
                'is_boarded': false,
              },
            ],
          },
        },
      ],
    });
    final overview = await SupabasePaymentsRepository(
      server.client,
      now: () => DateTime(2026, 12, 26, 14),
    ).loadPayments(BoraqPeriod.today);
    final record = overview.records.single;
    expect(record.bookingReference, '#BRQ-7');
    expect(record.route, 'دمشق – حلب');
    expect(record.passengerName, 'طارق');
    expect(overview.total(PaymentStatus.refunded), 150000);
    expect(overview.total(PaymentStatus.paid), 0);
    expect(server.requestTo('payments').url.queryParametersAll['created_at'], [
      'gte.2026-12-25T21:00:00.000Z',
      'lt.2026-12-26T21:00:00.000Z',
    ]);
  });

  testWidgets('totals, status and search', (tester) async {
    await tester.openScreen(testApp(), 'المدفوعات');
    // Two paid online, one in cash.
    expect(find.text('860,000 ل.س'), findsOneWidget);
    expect(find.text('220,000 ل.س'), findsNWidgets(2));
    await tester.tapKey('payment-filter-refunded');
    expect(find.text('لينا الخوري'), findsOneWidget);
    expect(find.text('طارق العلي'), findsNothing);
    await tester.enterText(find.byType(TextField), 'طارق');
    await tester.pumpAndSettle();
    expect(find.text('لا توجد دفعات مطابقة للتصفية الحالية'), findsOneWidget);
  });

  // An overflow raises a FlutterError, which fails the test.
  for (final width in [320.0, 390.0, 1280.0]) {
    testWidgets('fits at ${width.toInt()}px', (tester) async {
      await tester.openScreen(testApp(), 'المدفوعات', size: Size(width, 900));
      expect(find.text('سجل الدفعات'), findsOneWidget);
    });
  }
}
