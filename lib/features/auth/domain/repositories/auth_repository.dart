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

enum PasswordChangeFailure { wrongCurrentPassword, weakPassword, samePassword }

class PasswordChangeException implements Exception {
  const PasswordChangeException(this.failure);

  final PasswordChangeFailure failure;

  @override
  String toString() => 'PasswordChangeException: ${failure.name}';
}

/// Failures to sign in are reported as [SignInException].
abstract interface class AuthRepository {
  /// The session kept from an earlier visit, or null when signed out.
  Future<AdminSession?> restoreSession();

  Future<AdminSession> signIn({
    required String email,
    required String password,
  });

  Future<void> signOut();

  /// Changes the signed-in user's own details.
  Future<void> updateProfile({required String name, required String? phone});

  /// Known failures are reported as [PasswordChangeException].
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  /// Fires when a session ends, including when it expires.
  Stream<void> get sessionEnded;
}
