import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_project/features/dashboard/data/repositories/supabase_dashboard_repository.dart';
import 'package:boraq_project/features/dashboard/domain/entities/dashboard_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_dashboard_repository.dart';

import 'package:boraq_test_support/fake_supabase.dart';

void main() {
  // Every request for a table gets the same rows, so each row carries the
  // columns of all of them. It is 14:00 on 25 December in Syria.
  Map<String, Object?> trip(String departure, String status) => {
    'id': departure,
    'number': 1,
    'origin_city': 'دمشق',
    'destination_city': 'حلب',
    'departure_time': departure,
    'status': status,
    'seats': [1, 2, 3, 4],
    'bookings': [
      {'status': 'confirmed', 'passengers_count': 1},
      {'status': 'cancelled', 'passengers_count': 3},
    ],
    'bus': {'plate_number': '204-د'},
    'driver': {'full_name': 'خالد'},
  };
  Map<String, Object?> booking(int number, String createdAt) => {
    'number': number,
    'status': 'pending',
    'passengers_count': 1,
    'total_amount': 100.0,
    'created_at': createdAt,
    'trip': trip('2026-12-25T12:00:00Z', 'scheduled'),
    'passengers': [
      {
        'id': 'p$number',
        'full_name': 'ريم',
        'phone': '1',
        'national_id': '2',
        'seat_number': '1',
        'is_boarded': false,
      },
    ],
  };

  late FakeSupabase server;
  Future<DashboardSnapshot> load(Map<String, Object?> answers) {
    server = FakeSupabase(answers);
    return SupabaseDashboardRepository(
      server.client,
      now: () => designDate,
    ).loadDashboard();
  }

  test('counts today and yesterday by the Syrian day', () async {
    final snapshot = await load({
      'trips': [
        // 23:30 yesterday and 00:30 today in Syria.
        trip('2026-12-24T20:30:00Z', 'completed'),
        trip('2026-12-24T21:30:00Z', 'ongoing'),
        trip('2026-12-25T12:00:00Z', 'scheduled'),
        trip('2026-12-25T13:00:00Z', 'cancelled'),
      ],
      'bookings': [
        booking(2, '2026-12-24T22:00:00Z'),
        booking(1, '2026-12-24T10:00:00Z'),
      ],
      'payments': [
        {'amount': 500.0, 'updated_at': '2026-12-25T08:00:00Z'},
        {'amount': 200.0, 'updated_at': '2026-12-24T08:00:00Z'},
      ],
      'expenses': [
        {'amount': 70.0},
        {'amount': 30.0},
      ],
      'buses': [
        {'is_active': true, 'trips': <Object>[]},
        {
          'is_active': true,
          'trips': [
            {'id': 't'},
          ],
        },
        {'is_active': false, 'trips': <Object>[]},
      ],
    });
    final summary = snapshot.summary;
    expect((summary.tripsToday, summary.tripsYesterday), (2, 1));
    expect(summary.activeTrips, 1);
    expect((summary.bookingsToday, summary.bookingsYesterday), (1, 1));
    expect((summary.revenueTodaySyp, summary.revenueYesterdaySyp), (500, 200));
    expect(summary.expensesTodaySyp, 100);
    expect((summary.availableBuses, summary.totalBuses), (1, 3));
    // Cancelled bookings hold no seats.
    expect(summary.occupancyPercent, 25);
    expect(snapshot.tripStatistics[StatisticsPeriod.last7Days]!.total, 2);
    expect(snapshot.recentBookings.first.reference, '#BRQ-2');
    expect(snapshot.recentBookings.first.status, BookingStatus.pending);
    expect(snapshot.upcomingTrips.first.availableSeats, 3);
  });

  test('asks only for what it shows', () async {
    await load({
      for (final table in [
        'trips',
        'bookings',
        'payments',
        'expenses',
        'buses',
      ])
        table: <Object>[],
    });
    final payments = server.requestTo('payments').url.queryParametersAll;
    expect(payments['status'], ['eq.paid']);
    expect(payments['updated_at'], [
      'gte.2026-12-23T21:00:00.000Z',
      'lt.2026-12-25T21:00:00.000Z',
    ]);
    expect(
      server.requestTo('expenses').url.queryParameters['recorded_on'],
      'eq.2026-12-25',
    );
    final trips = [
      for (final request in server.requests)
        if (request.url.pathSegments.last == 'trips')
          request.url.queryParameters,
    ];
    expect(trips.where((it) => it['status'] == 'neq.cancelled'), hasLength(1));
    expect(
      trips.where((it) => it['status'] == 'eq.scheduled' && it['limit'] == '4'),
      hasLength(1),
    );
  });
}
