import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/session/admin_session.dart';
import '../../domain/repositories/auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  const SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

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

  Future<AdminSession> _loadSession() async {
    try {
      final userId = _client.auth.currentUser!.id;
      final (profile, unread, latest) = await (
        _client
            .from('profiles')
            .select('full_name,role,is_active,company:companies(name,city)')
            .eq('id', userId)
            .maybeSingle(),
        _client.from('notifications').count().eq('is_read', false),
        _client
            .from('notifications')
            .select('title,content')
            .order('created_at')
            .limit(5),
      ).wait;

      final role = switch (profile?['role']) {
        'company_admin' => AdminRole.companyAdmin,
        'employee' => AdminRole.employee,
        _ => throw const SignInException(SignInFailure.notDashboardUser),
      };
      if (profile!['is_active'] != true) {
        throw const SignInException(SignInFailure.accountInactive);
      }
      // The access rules hide a suspended company from its own staff.
      final company = profile['company'] as Map<String, dynamic>?;
      if (company == null) {
        throw const SignInException(SignInFailure.companyInactive);
      }
      return AdminSession(
        companyName: company['name'] as String,
        companyCity: company['city'] as String?,
        userName: profile['full_name'] as String,
        role: role,
        unreadNotifications: unread,
        latestNotifications: [
          for (final notification in latest)
            AdminNotification(
              title: notification['title'] as String,
              detail: notification['content'] as String,
            ),
        ],
      );
    } on SignInException {
      rethrow;
    } catch (_) {
      throw const SignInException(SignInFailure.unavailable);
    }
  }
}
