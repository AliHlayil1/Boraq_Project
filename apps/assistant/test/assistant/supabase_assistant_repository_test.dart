import 'dart:convert';

import 'package:boraq_assistant/assistant/data/supabase_assistant_repository.dart';
import 'package:boraq_assistant/assistant/domain/assigned_trip.dart';
import 'package:boraq_assistant/assistant/domain/assistant_repository.dart';
import 'package:boraq_shared/core/session/admin_session.dart';
import 'package:boraq_shared/features/auth/data/repositories/supabase_auth_repository.dart';
import 'package:boraq_shared/features/auth/domain/repositories/auth_repository.dart';
import 'package:boraq_shared/features/trips/domain/entities/trip.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:boraq_test_support/fake_supabase.dart';

void main() {
  const token = '7b0c1f1e-3a55-4c1b-9d0e-2f6f5c7a9b10';

  Map<String, Object?> passenger(String id, String seat) => {
    'id': id,
    'trip_id': 'trip-1',
    'full_name': 'راكب $seat',
    'seat_number': seat,
    'is_boarded': seat == '2',
  };

  late FakeSupabase server;
  late SupabaseAssistantRepository repository;
  setUp(() {
    server = FakeSupabase({
      'trips': [
        {
          'id': 'trip-1',
          'number': 12,
          'origin_city': 'دمشق',
          'destination_city': 'حلب',
          'departure_time': '2026-12-25T21:30:00+00:00',
          'arrival_time': '2026-12-26T02:00:00+00:00',
          'status': 'ongoing',
          'started_at': '2026-12-25T21:35:00+00:00',
          'ended_at': null,
          'bus': {'name': 'بولمان', 'plate_number': '204-د'},
          'trip_rest_stops': [
            {'name': 'حمص', 'duration_minutes': 15, 'position': 2},
            {'name': 'النبك', 'duration_minutes': 20, 'position': 1},
          ],
        },
      ],
      'assigned_trip_drivers': [
        {'trip_id': 'trip-1', 'full_name': 'خالد', 'phone': '0900'},
      ],
      'passengers': [passenger('p-10', '10'), passenger('p-2', '2')],
      'start_trip': null,
      'end_trip': null,
      'board_passenger': null,
    });
    repository = SupabaseAssistantRepository(
      server.client,
      now: () => DateTime(2026, 12, 26, 1),
    );
  });

  Object? bodyOf(String name) => jsonDecode(server.requestTo(name).body);

  Matcher refuses(AssistantRefusal refusal) => throwsA(
    isA<AssistantRefusedException>().having(
      (e) => e.refusal,
      'refusal',
      refusal,
    ),
  );

  test('a trip is read in Syrian time with its driver and stops', () async {
    final trips = await repository.loadTrips();
    final trip = trips.trips.single;
    expect(trips.current, same(trip));
    expect(trips.todayCount, 1);
    expect(trip.reference, '#TRP-12');
    expect(trip.departureAt, DateTime(2026, 12, 26, 0, 30));
    expect(trip.startedAt, DateTime(2026, 12, 26, 0, 35));
    expect(trip.endedAt, isNull);
    expect(trip.status, TripStatus.ongoing);
    expect(trip.driver, (name: 'خالد', phone: '0900'));
    expect(trip.restStops.map((stop) => stop.name), ['النبك', 'حمص']);
  });

  test('passengers come by seat, without private details', () async {
    final passengers = await repository.loadPassengers('trip-1');
    expect(passengers.map((it) => it.seat), ['2', '10']);
    expect(passengers.first.isBoarded, isTrue);
    final query = server.requestTo('passengers').url.queryParameters;
    expect(query['trip_id'], 'eq.trip-1');
    expect(query['select'], 'id,full_name,seat_number,is_boarded');
  });

  test('changes are sent to the database functions', () async {
    await repository.startTrip('trip-1');
    expect(bodyOf('start_trip'), {'p_trip_id': 'trip-1'});
    await repository.endTrip('trip-1');
    expect(bodyOf('end_trip'), {'p_trip_id': 'trip-1'});
    await repository.boardPassenger('p-2');
    expect(bodyOf('board_passenger'), {'p_passenger_id': 'p-2'});
  });

  test('a ticket gives its passengers and trip', () async {
    server.answers['scan_booking'] = [
      {
        'booking_id': 'booking-1',
        'passenger_id': 'p-2',
        'full_name': 'راكب',
        'seat_number': '2',
        'is_boarded': false,
      },
    ];
    // `single()` is answered with one object.
    server.answers['passengers'] = {'trip_id': 'trip-1'};
    final booking = await repository.scanTicket(' $token ');
    expect(bodyOf('scan_booking'), {'p_qr_token': token});
    expect(booking.tripId, 'trip-1');
    expect(booking.passengers.single.id, 'p-2');
  });

  test('other QR codes are refused without asking the server', () async {
    await expectLater(
      repository.scanTicket('https://example.com'),
      refuses(AssistantRefusal.ticketInvalid),
    );
    expect(server.requests, isEmpty);
  });

  test('refusals are translated; other errors are passed on', () async {
    for (final (message, refusal) in [
      ('ticket_invalid', AssistantRefusal.ticketInvalid),
      ('already_boarded', AssistantRefusal.alreadyBoarded),
    ]) {
      server.answers['board_passenger'] = FakeSupabase.error(400, {
        'code': 'P0001',
        'message': message,
      });
      await expectLater(repository.boardPassenger('p-2'), refuses(refusal));
    }
    for (final (message, refusal) in [
      ('not_allowed', AssistantRefusal.notAllowed),
      ('trip_not_scheduled', AssistantRefusal.tripChanged),
    ]) {
      server.answers['start_trip'] = FakeSupabase.error(400, {
        'code': 'P0001',
        'message': message,
      });
      await expectLater(repository.startTrip('trip-1'), refuses(refusal));
    }
    server.answers['end_trip'] = FakeSupabase.error(400, {'message': 'broken'});
    await expectLater(
      repository.endTrip('trip-1'),
      throwsA(isNot(isA<AssistantRefusedException>())),
    );
  });

  test('only assistants sign in to this app', () async {
    Future<AdminSession> signInAs(String role) => SupabaseAuthRepository(
      FakeSupabase({
        'token': FakeSupabase.token,
        'profiles': [
          {
            'full_name': 'رامي',
            'role': role,
            'is_active': true,
            'company': {'name': 'شركة الشام', 'city': null},
          },
        ],
      }).client,
      roles: const {AdminRole.assistant},
    ).signIn(email: 'a@example.com', password: 'secret');

    final session = await signInAs('assistant');
    expect(session.role, AdminRole.assistant);
    expect(session.userEmail, 'admin@example.com');
    for (final role in ['company_admin', 'employee', 'customer']) {
      await expectLater(
        signInAs(role),
        throwsA(
          isA<SignInException>().having(
            (e) => e.failure,
            'failure',
            SignInFailure.wrongApplication,
          ),
        ),
      );
    }
  });

  test('the current trip is the next one, not an old unstarted one', () {
    AssignedTrip trip(String id, DateTime departureAt) => AssignedTrip(
      id: id,
      reference: id,
      origin: 'دمشق',
      destination: 'حلب',
      departureAt: departureAt,
      arrivalAt: departureAt.add(const Duration(hours: 4)),
      status: TripStatus.scheduled,
      busName: '',
      busPlate: '',
      driver: (name: '', phone: ''),
      restStops: const [],
    );
    final old = trip('old', DateTime(2026, 12, 20, 8));
    final next = trip('next', DateTime(2026, 12, 26, 8));
    AssignedTrips at(List<AssignedTrip> trips) => AssignedTrips(
      generatedAt: DateTime(2026, 12, 26, 12),
      isDemo: false,
      trips: trips,
    );
    expect(at([next, old]).current, same(next));
    expect(at([next, old]).upcoming, [old]);
    expect(at([old]).current, same(old));
    expect(at([]).current, isNull);
  });
}
