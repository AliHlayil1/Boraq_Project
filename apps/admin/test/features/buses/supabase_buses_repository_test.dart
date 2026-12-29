import 'dart:convert';

import 'package:boraq_shared/core/seating/seat_layout.dart';
import 'package:boraq_project/features/buses/data/repositories/supabase_buses_repository.dart';
import 'package:boraq_project/features/buses/domain/entities/bus.dart';
import 'package:boraq_project/features/buses/domain/entities/bus_draft.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:boraq_test_support/fake_supabase.dart';

void main() {
  final layout = SeatLayout.fromTemplate(SeatTemplate.twoOne, rows: 2);
  final draft = BusDraft(
    name: ' بولمان ',
    plate: ' 100 ',
    layout: layout,
    isActive: false,
  );

  Map<String, Object?> row(String id, {Object trips = const <Object>[]}) => {
    'id': id,
    'name': 'بولمان',
    'plate_number': id,
    'seat_layout': layout.toJson(),
    'is_active': true,
    'trips': trips,
  };

  Matcher refuses(BusRefusal refusal) => throwsA(
    isA<BusRefusedException>().having((e) => e.refusal, 'refusal', refusal),
  );

  test('buses are read with their layout and whether they are out', () async {
    final server = FakeSupabase({
      'buses': [
        row('1'),
        row(
          '2',
          trips: [
            {'id': 'trip-1'},
          ],
        ),
      ],
    });
    final fleet = await SupabaseBusesRepository(server.client).loadBuses();
    expect(fleet.isDemo, isFalse);
    expect(fleet.buses.first.layout.seats, hasLength(6));
    expect(fleet.buses.map((bus) => bus.status), [
      BusStatus.available,
      BusStatus.onTrip,
    ]);
    final query = server.requestTo('buses').url.queryParameters;
    expect(query['trips.status'], 'eq.ongoing');
  });

  test('a new bus is saved under the signed-in company', () async {
    final server = await FakeSupabase.signedIn({
      'profiles': {'company_id': 'company-1'},
      'buses': null,
    });
    await SupabaseBusesRepository(server.client).addBus(draft);
    expect(jsonDecode(server.requestTo('buses').body), {
      'company_id': 'company-1',
      'name': 'بولمان',
      'plate_number': '100',
      'total_seats': 6,
      'seat_layout': layout.toJson(),
      'is_active': false,
    });
  });

  test('refused changes are explained', () async {
    final server = FakeSupabase({
      'buses': [
        {'id': 'bus-1'},
      ],
    });
    final repository = SupabaseBusesRepository(server.client);
    await repository.updateBus('bus-1', draft);
    final request = server.requestTo('buses');
    expect(request.method, 'PATCH');
    expect(request.url.queryParameters['id'], 'eq.bus-1');

    server.answers['buses'] = <Object>[];
    await expectLater(
      repository.updateBus('bus-1', draft),
      refuses(BusRefusal.notAllowed),
    );
    for (final (code, refusal) in [
      ('23505', BusRefusal.plateTaken),
      ('42501', BusRefusal.notAllowed),
    ]) {
      server.answers['buses'] = FakeSupabase.error(400, {
        'code': code,
        'message': 'refused',
      });
      await expectLater(repository.updateBus('bus-1', draft), refuses(refusal));
    }
  });
}
