import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/session/admin_session.dart';
import '../../domain/repositories/auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  const SupabaseAuthRepository(
    this._client, {
    this._roles = const {AdminRole.companyAdmin, AdminRole.employee},
  });

  /// The roles, by their name in the database.
  static const _roleNames = {
    'super_admin': AdminRole.superAdmin,
    'company_admin': AdminRole.companyAdmin,
    'employee': AdminRole.employee,
    'assistant': AdminRole.assistant,
    'customer': AdminRole.customer,
  };

  static const _withoutCompany = {AdminRole.superAdmin, AdminRole.customer};

  final SupabaseClient _client;

  /// Who may use this application.
  final Set<AdminRole> _roles;

  @override
  Stream<void> get sessionEnded => _client.auth.onAuthStateChange
      // Failed token refreshes arrive as errors; the client retries them.
      .handleError((Object _) {})
      .where((state) => state.event == AuthChangeEvent.signedOut);

  @override
  Future<AdminSession?> restoreSession() async =>
      _client.auth.currentSession == null ? null : _loadSession();

  @override
  Future<AdminSession> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _client.auth.signInWithPassword(email: email, password: password);
    } on AuthException catch (error) {
      throw SignInException(switch (error.code) {
        'invalid_credentials' => SignInFailure.wrongCredentials,
        'email_not_confirmed' => SignInFailure.emailNotConfirmed,
        'over_request_rate_limit' => SignInFailure.tooManyAttempts,
        'user_banned' => SignInFailure.accountInactive,
        _ => SignInFailure.unavailable,
      });
    } catch (_) {
      throw const SignInException(SignInFailure.unavailable);
    }
    return _loadSession();
  }

  @override
  Future<void> signOut() => _client.auth.signOut();

  @override
  Future<void> updateProfile({
    required String name,
    required String? phone,
  }) async {
    final updated = await _client
        .from('profiles')
        .update({'full_name': name, 'phone': phone})
        .eq('id', _client.auth.currentUser!.id)
        .select('id');
    // Rows the caller may not change are skipped without an error.
    if (updated.isEmpty) throw StateError('The profile was not updated');
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      // The server changes it without asking for the current one, so an
      // unattended screen would be enough to take over the account.
      await _client.auth.signInWithPassword(
        email: _client.auth.currentUser!.email,
        password: currentPassword,
      );
      await _client.auth.updateUser(UserAttributes(password: newPassword));
    } on AuthException catch (error) {
      throw switch (error.code) {
        'invalid_credentials' => const PasswordChangeException(
          PasswordChangeFailure.wrongCurrentPassword,
        ),
        'weak_password' => const PasswordChangeException(
          PasswordChangeFailure.weakPassword,
        ),
        'same_password' => const PasswordChangeException(
          PasswordChangeFailure.samePassword,
        ),
        _ => error,
      };
    }
  }

  Future<AdminSession> _loadSession() async {
    try {
      final userId = _client.auth.currentUser!.id;
      final profile = await _client
          .from('profiles')
          .select(
            'full_name,phone,role,is_active,company:companies(name,city,phone)',
          )
          .eq('id', userId)
          .maybeSingle();

      final role = _roleNames[profile?['role']];
      if (profile == null || role == null || !_roles.contains(role)) {
        throw const SignInException(SignInFailure.wrongApplication);
      }
      if (profile['is_active'] != true) {
        throw const SignInException(SignInFailure.accountInactive);
      }
      // The access rules hide a suspended company from its own staff.
      final company = profile['company'] as Map<String, dynamic>?;
      if (company == null && !_withoutCompany.contains(role)) {
        throw const SignInException(SignInFailure.companyInactive);
      }
      return AdminSession(
        companyName: company?['name'] as String? ?? AdminSession.platformName,
        companyCity: company?['city'] as String?,
        companyPhone: company?['phone'] as String?,
        userName: profile['full_name'] as String,
        userPhone: profile['phone'] as String?,
        userEmail: _client.auth.currentUser?.email,
        role: role,
      );
    } on SignInException {
      rethrow;
    } catch (_) {
      throw const SignInException(SignInFailure.unavailable);
    }
  }
}
