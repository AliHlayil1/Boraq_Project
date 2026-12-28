import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/customer_accounts.dart';

class SupabaseCustomerAccounts implements CustomerAccounts {
  const SupabaseCustomerAccounts(this._client);

  final SupabaseClient _client;

  static const _failures = {
    'user_already_exists': AccountFailure.emailTaken,
    'email_exists': AccountFailure.emailTaken,
    'email_address_invalid': AccountFailure.emailInvalid,
    'validation_failed': AccountFailure.emailInvalid,
    'weak_password': AccountFailure.weakPassword,
    'same_password': AccountFailure.samePassword,
    'otp_expired': AccountFailure.wrongCode,
    'over_request_rate_limit': AccountFailure.tooManyAttempts,
    'over_email_send_rate_limit': AccountFailure.tooManyAttempts,
    // The built-in email service serves the project's team only.
    'email_address_not_authorized': AccountFailure.emailNotSent,
  };

  /// The library reports an answer of 500 or more like a lost connection. Only
  /// the answer has a status, and it says when the email service failed.
  static AccountFailure? _serverFailure(AuthException error) {
    final status = int.tryParse(error.statusCode ?? '');
    if (status == null || status < 500) return null;
    return error.message.contains('Error sending')
        ? AccountFailure.emailNotSent
        : AccountFailure.serverError;
  }

  static Future<T> _call<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthException catch (error) {
      final failure = _failures[error.code] ?? _serverFailure(error);
      if (failure == null) rethrow;
      throw AccountException(failure);
    }
  }

  @override
  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await _call(
      () => _client.auth.signUp(
        email: email,
        password: password,
        data: {'full_name': name},
      ),
    );
    if (response.session != null) return false;
    // To protect its owner, the server answers for a known address as for a
    // new one, but without identities, and sends nothing.
    if (response.user?.identities?.isEmpty ?? false) {
      throw const AccountException(AccountFailure.emailTaken);
    }
    return true;
  }

  @override
  Future<void> confirmEmail({required String email, required String code}) =>
      _verify(email, code, OtpType.signup);

  @override
  Future<void> resendConfirmation(String email) =>
      _call(() => _client.auth.resend(email: email, type: OtpType.signup));

  @override
  Future<void> sendRecoveryCode(String email) =>
      _call(() => _client.auth.resetPasswordForEmail(email));

  @override
  Future<void> verifyRecoveryCode({
    required String email,
    required String code,
  }) => _verify(email, code, OtpType.recovery);

  @override
  Future<void> replacePassword(String password) =>
      _call(() => _client.auth.updateUser(UserAttributes(password: password)));

  Future<void> _verify(String email, String code, OtpType type) => _call(
    () => _client.auth.verifyOTP(email: email, token: code, type: type),
  );
}
