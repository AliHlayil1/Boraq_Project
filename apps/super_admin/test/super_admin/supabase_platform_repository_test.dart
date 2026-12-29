import 'dart:convert';

import 'package:boraq_shared/core/session/admin_session.dart';
import 'package:boraq_shared/features/auth/data/repositories/supabase_auth_repository.dart';
import 'package:boraq_shared/features/auth/domain/repositories/auth_repository.dart';
import 'package:boraq_super_admin/super_admin/data/supabase_platform_repository.dart';
import 'package:boraq_super_admin/super_admin/domain/company.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FunctionException;

import 'package:boraq_test_support/fake_supabase.dart';

void main() {
  const admin = NewCompanyAdmin(
    name: ' سامر ',
    phone: ' ',
    email: ' samer@example.com ',
    password: ' spaces count ',
  );
  const details = CompanyDetails(name: ' قاسيون ', city: ' ', phone: ' 011 ');
  Matcher refuses(PlatformRefusal refusal) => throwsA(
    isA<PlatformRefusedException>().having(
      (error) => error.refusal,
      'refusal',
      refusal,
    ),
  );

  Map<String, Object?> company(
    String id, {
    bool isActive = true,
    bool acceptsBookings = true,
  }) => {
    'id': id,
    'name': 'شركة $id',
    'city': null,
    'phone': '011',
    'is_active': isActive,
    'accepts_bookings': acceptsBookings,
    'created_at': '2026-12-26T22:30:00+00:00',
    'employees': 1,
    'assistants': 2,
    'drivers': 3,
    'buses': 4,
    'trips_today': 5,
    'bookings_this_month': 6,
    'ongoing_trips': 7,
    'booked_trips': 8,
    'open_bookings': 9,
  };

  test('companies and their admins are read', () async {
    final server = FakeSupabase({
      'platform_overview': {
        'companies': [
          company('a'),
          company('b', acceptsBookings: false),
          company('c', isActive: false, acceptsBookings: false),
        ],
        'admins': [
          {
            'id': '1',
            'company_id': 'b',
            'full_name': 'سامر',
            'phone': null,
            'email': 'samer@example.com',
            'is_active': false,
          },
        ],
      },
    });
    final platform = await SupabasePlatformRepository(server.client)
        .loadPlatform();
    expect(platform.isDemo, isFalse);
    expect(platform.companies.map((it) => it.status), CompanyStatus.values);
    final first = platform.companies.first;
    // Already the next day in Syria.
    expect(first.createdAt, DateTime(2026, 12, 27, 1, 30));
    expect(first.staff, 3);
    expect(
      [
        first.drivers,
        first.buses,
        first.tripsToday,
        first.bookingsThisMonth,
        first.ongoingTrips,
        first.bookedTrips,
        first.openBookings,
      ],
      [3, 4, 5, 6, 7, 8, 9],
    );
    expect(platform.adminsOf('a'), isEmpty);
    expect(platform.adminsOf('b').single.companyName, 'شركة b');
    expect(platform.adminsOf('b').single.isActive, isFalse);
  });

  test('admins are created by the server function', () async {
    final server = FakeSupabase({
      'create-company-admin': {'id': 'new'},
    });
    final repository = SupabasePlatformRepository(server.client);
    final account = {
      'full_name': 'سامر',
      'phone': null,
      'email': 'samer@example.com',
      'password': ' spaces count ',
    };
    Object? sent() => jsonDecode(server.requestTo('create-company-admin').body);

    await repository.addCompany(details, admin);
    expect(sent(), {
      ...account,
      'company': {'name': 'قاسيون', 'city': null, 'phone': '011'},
    });
    await repository.addAdmin('a', admin);
    expect(sent(), {...account, 'company_id': 'a'});

    for (final (status, error, refusal) in [
      (409, 'email_taken', PlatformRefusal.emailTaken),
      (400, 'weak_password', PlatformRefusal.weakPassword),
      (400, 'invalid', PlatformRefusal.invalidDetails),
      (403, 'not_allowed', PlatformRefusal.notAllowed),
      (404, 'whatever', PlatformRefusal.serviceMissing),
    ]) {
      server.answers['create-company-admin'] = FakeSupabase.error(status, {
        'error': error,
      });
      await expectLater(repository.addAdmin('a', admin), refuses(refusal));
    }
    server.answers['create-company-admin'] = FakeSupabase.error(500, {
      'error': 'unavailable',
    });
    await expectLater(
      repository.addCompany(details, admin),
      throwsA(isA<FunctionException>()),
    );
  });

  test('a company is edited, and a skipped row is a refusal', () async {
    final server = FakeSupabase({
      'companies': [
        {'id': 'a'},
      ],
    });
    final repository = SupabasePlatformRepository(server.client);
    await repository.updateCompany('a', details);
    final request = server.requestTo('companies');
    expect(request.method, 'PATCH');
    expect(request.url.queryParameters['id'], 'eq.a');
    expect(jsonDecode(request.body), {
      'name': 'قاسيون',
      'city': null,
      'phone': '011',
    });
    server.answers['companies'] = <Object>[];
    await expectLater(
      repository.updateCompany('a', details),
      refuses(PlatformRefusal.notAllowed),
    );
  });

  test('statuses change through the database functions', () async {
    final server = FakeSupabase({'deactivate_company': false});
    final repository = SupabasePlatformRepository(server.client);
    expect(await repository.deactivateCompany('a'), isFalse);
    server.answers['deactivate_company'] = true;
    expect(await repository.deactivateCompany('a'), isTrue);
    expect(jsonDecode(server.requestTo('deactivate_company').body), {
      'p_company_id': 'a',
    });
    await repository.activateCompany('a');
    expect(jsonDecode(server.requestTo('activate_company').body), {
      'p_company_id': 'a',
    });
    await repository.setAdminActive('1', isActive: false);
    expect(jsonDecode(server.requestTo('set_account_active').body), {
      'p_user_id': '1',
      'p_is_active': false,
    });
    server.answers['deactivate_company'] = FakeSupabase.error(400, {
      'code': 'P0001',
      'message': 'not_allowed',
    });
    await expectLater(
      repository.deactivateCompany('a'),
      refuses(PlatformRefusal.notAllowed),
    );
  });

  test('only a Super Admin signs in, without a company', () async {
    Future<AdminSession> signInAs(String role, Object? company) =>
        SupabaseAuthRepository(
          FakeSupabase({
            'token': FakeSupabase.token,
            'profiles': [
              {
                'full_name': 'طارق',
                'role': role,
                'is_active': true,
                'company': company,
              },
            ],
          }).client,
          roles: const {AdminRole.superAdmin},
        ).signIn(email: 'a@example.com', password: 'secret');

    final session = await signInAs('super_admin', null);
    expect(session.role, AdminRole.superAdmin);
    expect(session.companyName, AdminSession.platformName);
    for (final role in ['company_admin', 'employee', 'assistant', 'customer']) {
      await expectLater(
        signInAs(role, {'name': 'شركة'}),
        throwsA(
          isA<SignInException>().having(
            (error) => error.failure,
            'failure',
            SignInFailure.wrongApplication,
          ),
        ),
        reason: role,
      );
    }
  });
}
