import 'dart:convert';

import 'package:boraq_customer/customer/data/supabase_customer_accounts.dart';
import 'package:boraq_customer/customer/domain/customer_accounts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import 'package:boraq_test_support/fake_supabase.dart';

void main() {
  const email = 'rami@example.com';

  /// What the server answers to a sign-up that opens no session.
  Map<String, Object?> newUser({required bool hasIdentity}) => {
    'id': 'user-2',
    'email': email,
    'aud': 'authenticated',
    'app_metadata': <String, Object?>{},
    'user_metadata': <String, Object?>{},
    'created_at': '2026-12-27T10:00:00Z',
    'identities': [
      if (hasIdentity)
        {
          'id': 'user-2',
          'user_id': 'user-2',
          'identity_id': 'identity-1',
          'provider': 'email',
          'identity_data': <String, Object?>{},
          'created_at': '2026-12-27T10:00:00Z',
          'last_sign_in_at': '2026-12-27T10:00:00Z',
        },
    ],
  };

  late FakeSupabase server;
  late SupabaseCustomerAccounts accounts;
  setUp(() {
    server = FakeSupabase({
      'signup': newUser(hasIdentity: true),
      'verify': FakeSupabase.token,
      'resend': <String, Object?>{},
      'recover': <String, Object?>{},
      'user': FakeSupabase.token['user'],
    });
    accounts = SupabaseCustomerAccounts(server.client);
  });

  Map<String, dynamic> bodyOf(String name) =>
      jsonDecode(server.requestTo(name).body) as Map<String, dynamic>;

  Future<bool> register() =>
      accounts.register(name: 'رامي', email: email, password: 'secret 123');

  Matcher failsWith(AccountFailure failure) => throwsA(
    isA<AccountException>().having((e) => e.failure, 'failure', failure),
  );

  test('registering sends the name and asks for a code', () async {
    expect(await register(), isTrue);
    final body = bodyOf('signup');
    expect(body['email'], email);
    expect(body['password'], 'secret 123');
    // The database takes the profile's name from here.
    expect(body['data'], {'full_name': 'رامي'});
    expect(server.client.auth.currentSession, isNull);
  });

  test('no code is needed when the server opens a session', () async {
    server.answers['signup'] = FakeSupabase.token;
    expect(await register(), isFalse);
    expect(server.client.auth.currentSession, isNotNull);
  });

  test('a user without identities means the email is taken', () async {
    server.answers['signup'] = newUser(hasIdentity: false);
    await expectLater(register(), failsWith(AccountFailure.emailTaken));
  });

  test('confirming the email verifies a signup code', () async {
    await accounts.confirmEmail(email: email, code: '123456');
    expect(bodyOf('verify'), containsPair('type', 'signup'));
    expect(bodyOf('verify'), containsPair('email', email));
    expect(bodyOf('verify'), containsPair('token', '123456'));
    expect(server.client.auth.currentSession, isNotNull);
  });

  test(
    'a recovery code opens the session that replaces the password',
    () async {
      await accounts.sendRecoveryCode(email);
      expect(bodyOf('recover'), containsPair('email', email));

      await accounts.verifyRecoveryCode(email: email, code: '654321');
      expect(bodyOf('verify'), containsPair('type', 'recovery'));
      expect(bodyOf('verify'), containsPair('email', email));
      expect(bodyOf('verify'), containsPair('token', '654321'));

      await accounts.replacePassword('new secret');
      final request = server.requestTo('user');
      expect(request.method, 'PUT');
      expect(jsonDecode(request.body), {'password': 'new secret'});
      expect(
        request.headers['Authorization'],
        'Bearer ${FakeSupabase.token['access_token']}',
      );
    },
  );

  test('a new signup code can be asked for', () async {
    await accounts.resendConfirmation(email);
    expect(bodyOf('resend'), containsPair('type', 'signup'));
    expect(bodyOf('resend'), containsPair('email', email));
  });

  test('server errors become account failures', () async {
    final signup = ('signup', register);
    final verify = (
      'verify',
      () => accounts.confirmEmail(email: email, code: '000000'),
    );
    final recovery = (
      'verify',
      () => accounts.verifyRecoveryCode(email: email, code: '000000'),
    );
    final resend = ('resend', () => accounts.resendConfirmation(email));
    final recover = ('recover', () => accounts.sendRecoveryCode(email));
    for (final ((path, call), status, code, failure) in [
      (signup, 422, 'user_already_exists', AccountFailure.emailTaken),
      (signup, 422, 'email_exists', AccountFailure.emailTaken),
      (signup, 400, 'email_address_invalid', AccountFailure.emailInvalid),
      (signup, 400, 'validation_failed', AccountFailure.emailInvalid),
      (signup, 422, 'weak_password', AccountFailure.weakPassword),
      (
        signup,
        400,
        'email_address_not_authorized',
        AccountFailure.emailNotSent,
      ),
      (verify, 403, 'otp_expired', AccountFailure.wrongCode),
      (recovery, 403, 'otp_expired', AccountFailure.wrongCode),
      (
        resend,
        429,
        'over_email_send_rate_limit',
        AccountFailure.tooManyAttempts,
      ),
      (recover, 429, 'over_request_rate_limit', AccountFailure.tooManyAttempts),
    ]) {
      server.answers[path] = FakeSupabase.error(status, {
        'code': code,
        'message': code,
      });
      await expectLater(call(), failsWith(failure), reason: '$path $code');
    }
  });

  test('a password like the old one is refused', () async {
    await accounts.verifyRecoveryCode(email: email, code: '654321');
    server.answers['user'] = FakeSupabase.error(422, {
      'code': 'same_password',
      'message': 'same_password',
    });
    await expectLater(
      accounts.replacePassword('old secret'),
      failsWith(AccountFailure.samePassword),
    );
  });

  test('unknown errors are passed on', () async {
    server.answers['signup'] = FakeSupabase.error(400, {
      'code': 'unexpected_failure',
      'message': 'broken',
    });
    await expectLater(register(), throwsA(isA<AuthException>()));
  });

  test('a failing server is told apart from a lost connection', () async {
    for (final (message, failure) in [
      ('Error sending confirmation email', AccountFailure.emailNotSent),
      ('Database error saving new user', AccountFailure.serverError),
    ]) {
      server.answers['signup'] = FakeSupabase.error(500, {
        'code': 'unexpected_failure',
        'message': message,
      });
      await expectLater(register(), failsWith(failure));
    }
  });
}
