import 'dart:convert';

import 'package:boraq_project/features/trips/data/repositories/supabase_trips_repository.dart';
import 'package:boraq_shared/features/trips/domain/entities/trip.dart';
import 'package:boraq_project/features/trips/domain/entities/trip_draft.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:boraq_test_support/fake_supabase.dart';

void main() {
  final now = DateTime(2026, 12, 25, 14);

  final row = {
    'id': 'trip-1',
    'number': 12,
    'origin_city': 'دمشق',
    'destination_city': 'حلب',
    'departure_time': '2026-12-25T11:30:00+00:00',
    'arrival_time': '2026-12-25T16:00:00+00:00',
    'price_syp': 150000.00,
    'status': 'ongoing',
    'seats': [
      for (var i = 1; i <= 8; i++) {'number': '$i'},
    ],
    'bus': {'id': 'bus-1', 'name': 'بولمان', 'plate_number': '204-د'},
    'driver': {'id': 'driver-1', 'full_name': 'خالد'},
    'assistant': {'id': 'assistant-1', 'full_name': 'سامر'},
    'trip_rest_stops': [
      {'name': 'حمص', 'duration_minutes': 15, 'position': 2},
      {'name': 'النبك', 'duration_minutes': 20, 'position': 1},
    ],
    'expenses': [
      {
        'type': 'وقود',
        'amount': 5000.00,
        'description': 'ديزل',
        'recorded_on': '2026-12-25',
        'created_at': '2026-12-25T12:00:00+00:00',
      },
    ],
    'bookings': [
      {'passengers_count': 3, 'status': 'confirmed'},
      {'passengers_count': 1, 'status': 'pending'},
      {'passengers_count': 2, 'status': 'cancelled'},
      {'passengers_count': 2, 'status': 'rejected'},
    ],
  };

  late FakeSupabase server;
  late SupabaseTripsRepository repository;
  setUp(() {
    server = FakeSupabase({
      'trips': [row],
      'buses': [
        {
          'id': 'bus-1',
          'name': 'بولمان',
          'plate_number': '204-د',
          'total_seats': 44,
        },
      ],
      'drivers': [
        {'id': 'driver-1', 'full_name': 'خالد'},
      ],
      'profiles': [
        {'id': 'assistant-1', 'full_name': 'سامر'},
      ],
      'create_trip': 'trip-2',
    });
    repository = SupabaseTripsRepository(server.client, now: () => now);
  });

  Map<String, dynamic> bodyOf(String name) =>
      jsonDecode(server.requestTo(name).body) as Map<String, dynamic>;

  test('a trip is read with its seats, stops, expenses and bookings', () async {
    final overview = await repository.loadTrips();
    expect(overview.isDemo, isFalse);
    final trip = overview.trips.single;
    expect(trip.reference, '#TRP-12');
    expect(trip.departureAt, DateTime(2026, 12, 25, 14, 30));
    expect(trip.priceSyp, 150000);
    expect(trip.status, TripStatus.ongoing);
    expect(trip.bus.seatCount, 8);
    expect(trip.bookedSeats, 4);
    expect(trip.restStops.map((stop) => stop.name), ['النبك', 'حمص']);
    expect(trip.expenses.single.recordedOn, DateTime(2026, 12, 25));
    // Loaded separately, yet the same choice in the form.
    expect(overview.buses, [trip.bus]);
    expect(overview.drivers, [trip.driver]);
    expect(overview.assistants, [trip.assistant]);
  });

  test('every trip is asked for unless a day is chosen', () async {
    await repository.loadTrips();
    final query = server.requestTo('trips').url.queryParameters;
    expect(query, isNot(contains('or')));
    expect(query, isNot(contains('departure_time')));
  });

  test('today and the chosen day are asked for in Syrian time', () async {
    await repository.loadTrips(day: DateTime(2026, 12, 31, 9));
    expect(
      server.requestTo('trips').url.queryParameters['or'],
      '(and(departure_time.gte.2026-12-24T21:00:00.000Z,'
      'departure_time.lt.2026-12-25T21:00:00.000Z),'
      'and(departure_time.gte.2026-12-30T21:00:00.000Z,'
      'departure_time.lt.2026-12-31T21:00:00.000Z))',
    );
    final staff = server.requestTo('profiles').url.queryParameters;
    expect(staff['role'], 'eq.assistant');
    expect(staff['is_active'], 'eq.true');
  });

  test('changes are sent to the database functions', () async {
    final trip = (await repository.loadTrips()).trips.single;
    await repository.scheduleTrip(TripDraft.fromTrip(trip));
    final shared = {
      'p_assistant_id': 'assistant-1',
      'p_origin_city': 'دمشق',
      'p_destination_city': 'حلب',
      'p_departure_time': '2026-12-25T11:30:00.000Z',
      'p_arrival_time': '2026-12-25T16:00:00.000Z',
      'p_price_syp': 150000,
      'p_rest_stops': [
        {'name': 'النبك', 'duration_minutes': 20},
        {'name': 'حمص', 'duration_minutes': 15},
      ],
    };
    expect(bodyOf('create_trip'), {
      ...shared,
      'p_bus_id': 'bus-1',
      'p_driver_id': 'driver-1',
    });
    await repository.updateTrip('trip-1', TripDraft.fromTrip(trip));
    expect(bodyOf('update_trip'), {...shared, 'p_trip_id': 'trip-1'});
    await repository.cancelTrip('trip-1');
    expect(bodyOf('cancel_trip'), {'p_trip_id': 'trip-1'});
    await repository.addExpense('trip-1', trip.expenses.single);
    expect(bodyOf('expenses'), {
      'trip_id': 'trip-1',
      'type': 'وقود',
      'amount': 5000,
      'description': 'ديزل',
      'recorded_on': '2026-12-25',
    });
  });

  test('refusals are translated; other errors are passed on', () async {
    Future<void> cancelWith(Map<String, Object?> error) {
      server.answers['cancel_trip'] = FakeSupabase.error(400, error);
      return repository.cancelTrip('trip-1');
    }

    Matcher refuses(TripRefusal refusal) => throwsA(
      isA<TripRefusedException>().having((e) => e.refusal, 'refusal', refusal),
    );
    await expectLater(
      cancelWith({'code': 'P0001', 'message': 'trip_not_scheduled'}),
      refuses(TripRefusal.tripNotScheduled),
    );
    await expectLater(
      cancelWith({'code': '42501', 'message': 'row-level security'}),
      refuses(TripRefusal.notAllowed),
    );
    await expectLater(
      cancelWith({'code': 'XX000', 'message': 'broken'}),
      throwsA(isNot(isA<TripRefusedException>())),
    );
  });
}
