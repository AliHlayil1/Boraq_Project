import 'dart:convert';

import 'package:boraq_project/features/drivers/data/repositories/supabase_drivers_repository.dart';
import 'package:boraq_project/features/drivers/domain/entities/driver.dart';
import 'package:boraq_project/features/drivers/domain/entities/driver_draft.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'package:boraq_test_support/fake_supabase.dart';

void main() {
  final draft = DriverDraft(
    name: ' خالد المحمد ',
    phone: ' 0932 ',
    licenseNumber: ' ',
    isActive: false,
  );
  const saved = {
    'full_name': 'خالد المحمد',
    'phone': '0932',
    'license_number': null,
    'is_active': false,
  };
  final notAllowed = throwsA(isA<DriverChangeNotAllowedException>());

  test('drivers are read with whether they are out', () async {
    Map<String, Object?> row(String id, {String? license, List? trips}) => {
      'id': id,
      'full_name': 'خالد',
      'phone': '0932',
      'license_number': license,
      'is_active': id != '3',
      'trips': trips ?? <Object>[],
    };
    final server = FakeSupabase({
      'drivers': [
        row('1', license: '40218'),
        row(
          '2',
          trips: [
            {'id': 'trip-1'},
          ],
        ),
        row('3'),
      ],
    });
    final roster = await SupabaseDriversRepository(server.client).loadDrivers();
    expect(roster.isDemo, isFalse);
    expect(roster.drivers.map((driver) => driver.licenseNumber), [
      '40218',
      null,
      null,
    ]);
    expect(roster.drivers.map((driver) => driver.status), [
      DriverStatus.available,
      DriverStatus.onTrip,
      DriverStatus.inactive,
    ]);
    final query = server.requestTo('drivers').url.queryParameters;
    expect(query['trips.status'], 'eq.ongoing');
  });

  test('a new driver is saved under the signed-in company', () async {
    final server = await FakeSupabase.signedIn({
      'profiles': {'company_id': 'company-1'},
      'drivers': null,
    });
    await SupabaseDriversRepository(server.client).addDriver(draft);
    expect(jsonDecode(server.requestTo('drivers').body), {
      ...saved,
      'company_id': 'company-1',
    });
  });

  test('an edit changes only the chosen driver', () async {
    final server = FakeSupabase({
      'drivers': [
        {'id': 'driver-1'},
      ],
    });
    await SupabaseDriversRepository(server.client)
        .updateDriver('driver-1', draft);
    final request = server.requestTo('drivers');
    expect(request.method, 'PATCH');
    expect(request.url.queryParameters['id'], 'eq.driver-1');
    expect(jsonDecode(request.body), saved);
  });

  test('refusals are told apart from other failures', () async {
    final server = FakeSupabase({'drivers': <Object>[]});
    final repository = SupabaseDriversRepository(server.client);
    await expectLater(repository.updateDriver('driver-1', draft), notAllowed);

    void answer(String code) => server.answers['drivers'] = FakeSupabase.error(
      400,
      {'code': code, 'message': 'refused'},
    );
    answer('42501');
    await expectLater(repository.updateDriver('driver-1', draft), notAllowed);
    answer('23514');
    await expectLater(
      repository.updateDriver('driver-1', draft),
      throwsA(isA<PostgrestException>()),
    );
  });
}
