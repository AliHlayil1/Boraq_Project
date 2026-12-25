import '../../../../core/session/admin_session.dart';

enum SignInFailure {
  wrongCredentials,
  emailNotConfirmed,
  tooManyAttempts,

  /// The account belongs to another Boraq application.
  notDashboardUser,
  accountInactive,
  companyInactive,

  /// The server could not be reached or did not answer as expected.
  unavailable,
}

class SignInException implements Exception {
  const SignInException(this.failure);

  final SignInFailure failure;

  @override
  String toString() => 'SignInException: ${failure.name}';
}

/// Failures are reported as [SignInException].
abstract interface class AuthRepository {
  /// The session kept from an earlier visit, or null when signed out.
  Future<AdminSession?> restoreSession();

  Future<AdminSession> signIn({
    required String email,
    required String password,
  });

  Future<void> signOut();

  /// Fires when a session ends, including when it expires.
  Stream<void> get sessionEnded;
}
