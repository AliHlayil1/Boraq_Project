enum AccountFailure {
  emailTaken,
  emailInvalid,
  weakPassword,
  samePassword,
  wrongCode,
  tooManyAttempts,

  /// The server could not send the email.
  emailNotSent,

  /// The server was reached but failed.
  serverError,
}

class AccountException implements Exception {
  const AccountException(this.failure);

  final AccountFailure failure;

  @override
  String toString() => 'AccountException: ${failure.name}';
}

/// Creating and recovering a customer's own account with emailed codes. Known
/// failures are reported as [AccountException].
abstract interface class CustomerAccounts {
  /// Returns whether a code from the email is needed before signing in.
  Future<bool> register({
    required String name,
    required String email,
    required String password,
  });

  /// Opens a session on the server.
  Future<void> confirmEmail({required String email, required String code});

  Future<void> resendConfirmation(String email);

  Future<void> sendRecoveryCode(String email);

  /// Opens a session on the server, in which the password can be replaced.
  Future<void> verifyRecoveryCode({
    required String email,
    required String code,
  });

  Future<void> replacePassword(String password);
}
