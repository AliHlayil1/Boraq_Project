import 'dart:convert';

import 'package:boraq_project/core/session/admin_session.dart';
import 'package:boraq_project/features/auth/data/repositories/supabase_auth_repository.dart';
import 'package:boraq_project/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_supabase.dart';

void main() {
  String part(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  final expiry =
      DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/
      1000;
  final token = {
    'access_token':
        '${part({'alg': 'HS256', 'typ': 'JWT'})}.'
        '${part({'sub': 'user-1', 'exp': expiry})}.${part('signature')}',
    'token_type': 'bearer',
    'expires_in': 3600,
    'refresh_token': 'refresh',
    'user': {
      'id': 'user-1',
      'aud': 'authenticated',
      'app_metadata': <String, Object?>{},
      'user_metadata': <String, Object?>{},
      'created_at': '2026-12-26T10:00:00Z',
    },
  };

  Map<String, Object?> profile({
    String role = 'company_admin',
    bool isActive = true,
    Object? company = const {'name': 'شركة الشام', 'city': 'دمشق'},
  }) => {
    'full_name': 'ليلى حسن',
    'role': role,
    'is_active': isActive,
    'company': company,
  };

  Future<AdminSession> signIn(FakeSupabase server) =>
      SupabaseAuthRepository(server.client)
          .signIn(email: 'a@example.com', password: 'secret');

  FakeSupabase serverWith(Object? profile) => FakeSupabase({
    'token': token,
    'profiles': [?profile],
    'notifications': [
      {'title': 'حجز جديد', 'content': 'دمشق – حلب'},
    ],
  });

  Matcher failsWith(SignInFailure failure) => throwsA(
    isA<SignInException>().having((e) => e.failure, 'failure', failure),
  );

  test('signing in loads the name, role, company and notifications', () async {
    final server = serverWith(profile());
    final session = await signIn(server);
    expect(session.userName, 'ليلى حسن');
    expect(session.role, AdminRole.companyAdmin);
    expect(session.companyName, 'شركة الشام');
    expect(session.unreadNotifications, 3);
    expect(session.latestNotifications.single.title, 'حجز جديد');

    final request = server.requestTo('profiles');
    expect(request.url.queryParameters['id'], 'eq.user-1');
    expect(request.headers['Authorization'], 'Bearer ${token['access_token']}');
  });

  test('accounts that may not use the dashboard are refused', () async {
    for (final (row, failure) in [
      (null, SignInFailure.notDashboardUser),
      (profile(role: 'customer'), SignInFailure.notDashboardUser),
      (profile(role: 'assistant'), SignInFailure.notDashboardUser),
      (profile(role: 'super_admin'), SignInFailure.notDashboardUser),
      (profile(isActive: false), SignInFailure.accountInactive),
      (profile(company: null), SignInFailure.companyInactive),
    ]) {
      await expectLater(signIn(serverWith(row)), failsWith(failure));
    }
  });

  test('server errors are translated', () async {
    for (final (code, failure) in [
      ('invalid_credentials', SignInFailure.wrongCredentials),
      ('email_not_confirmed', SignInFailure.emailNotConfirmed),
      ('over_request_rate_limit', SignInFailure.tooManyAttempts),
      ('unexpected_failure', SignInFailure.unavailable),
    ]) {
      final server = FakeSupabase({
        'token': FakeSupabase.error(400, {'code': code, 'message': code}),
      });
      await expectLater(signIn(server), failsWith(failure));
    }
    final broken = serverWith(profile())
      ..answers['profiles'] = FakeSupabase.error(400, {'message': 'broken'});
    await expectLater(signIn(broken), failsWith(SignInFailure.unavailable));
  });

  test('without a saved session there is nothing to restore', () async {
    final server = serverWith(profile());
    final repository = SupabaseAuthRepository(server.client);
    expect(await repository.restoreSession(), isNull);
    expect(server.requests, isEmpty);
  });

  test('signing out ends the session', () async {
    final server = serverWith(profile())..answers['logout'] = null;
    final repository = SupabaseAuthRepository(server.client);
    await repository.signIn(email: 'a@example.com', password: 'secret');
    expect(await repository.restoreSession(), isNotNull);
    final ended = expectLater(repository.sessionEnded, emits(anything));
    await repository.signOut();
    await ended;
    expect(await repository.restoreSession(), isNull);
  });
}
