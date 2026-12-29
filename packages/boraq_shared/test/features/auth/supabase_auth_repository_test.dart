import 'dart:convert';

import 'package:boraq_shared/core/session/admin_session.dart';
import 'package:boraq_shared/features/auth/data/repositories/supabase_auth_repository.dart';
import 'package:boraq_shared/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:boraq_test_support/fake_supabase.dart';

void main() {
  final token = FakeSupabase.token;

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
  });

  Matcher failsWith(SignInFailure failure) => throwsA(
    isA<SignInException>().having((e) => e.failure, 'failure', failure),
  );

  test('signing in loads the name, role and company', () async {
    final server = serverWith(profile());
    final session = await signIn(server);
    expect(session.userName, 'ليلى حسن');
    expect(session.role, AdminRole.companyAdmin);
    expect(session.companyName, 'شركة الشام');

    final request = server.requestTo('profiles');
    expect(request.url.queryParameters['id'], 'eq.user-1');
    expect(request.headers['Authorization'], 'Bearer ${token['access_token']}');
  });

  test('accounts that may not use the dashboard are refused', () async {
    for (final (row, failure) in [
      (null, SignInFailure.wrongApplication),
      (profile(role: 'customer'), SignInFailure.wrongApplication),
      (profile(role: 'assistant'), SignInFailure.wrongApplication),
      (profile(role: 'super_admin'), SignInFailure.wrongApplication),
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

  test('a user changes their own details only', () async {
    final server = await FakeSupabase.signedIn({
      'profiles': [
        {'id': 'user-1'},
      ],
    });
    final repository = SupabaseAuthRepository(server.client);
    await repository.updateProfile(name: 'ليلى', phone: null);
    final request = server.requestTo('profiles');
    expect(request.url.queryParameters['id'], 'eq.user-1');
    expect(jsonDecode(request.body), {'full_name': 'ليلى', 'phone': null});

    server.answers['profiles'] = <Object>[];
    await expectLater(
      repository.updateProfile(name: 'ليلى', phone: null),
      throwsStateError,
    );
  });

  test('the current password is checked before changing it', () async {
    final server = await FakeSupabase.signedIn({'user': token['user']});
    final repository = SupabaseAuthRepository(server.client);
    Future<void> change() => repository.changePassword(
      currentPassword: 'old secret',
      newPassword: 'new secret',
    );
    await change();
    expect(
      jsonDecode(server.requestTo('token').body),
      containsPair('password', 'old secret'),
    );
    expect(
      jsonDecode(server.requestTo('user').body),
      containsPair('password', 'new secret'),
    );

    Matcher refuses(PasswordChangeFailure failure) => throwsA(
      isA<PasswordChangeException>().having(
        (e) => e.failure,
        'failure',
        failure,
      ),
    );
    for (final (code, failure) in [
      ('weak_password', PasswordChangeFailure.weakPassword),
      ('same_password', PasswordChangeFailure.samePassword),
    ]) {
      server.answers['user'] = FakeSupabase.error(422, {
        'code': code,
        'message': code,
      });
      await expectLater(change(), refuses(failure));
    }
    server.requests.clear();
    server.answers['token'] = FakeSupabase.error(400, {
      'code': 'invalid_credentials',
      'message': 'invalid',
    });
    await expectLater(
      change(),
      refuses(PasswordChangeFailure.wrongCurrentPassword),
    );
    expect(server.requests.map((it) => it.url.pathSegments.last), ['token']);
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
