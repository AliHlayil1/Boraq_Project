import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/session/admin_session.dart';
import '../data/auth_repository_provider.dart';
import '../domain/repositories/auth_repository.dart';

enum AuthStatus {
  /// Checking for a session from an earlier visit.
  restoring,

  /// That check failed, and may work when retried.
  restoreFailed,
  signedOut,
  signingIn,
  signedIn,
}

class AuthState {
  const AuthState(this.status, {this.session, this.failure});

  final AuthStatus status;

  /// Set only while signed in.
  final AdminSession? session;

  /// Why the last attempt to sign in was refused.
  final SignInFailure? failure;
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

/// The signed-in staff member, or null.
final sessionProvider = Provider<AdminSession?>(
  (ref) => ref.watch(authControllerProvider.select((auth) => auth.session)),
);

class AuthController extends Notifier<AuthState> {
  AuthRepository get _repository => ref.read(authRepositoryProvider);

  @override
  AuthState build() {
    final ended = ref.watch(authRepositoryProvider).sessionEnded.listen((_) {
      if (state.status == AuthStatus.signedIn) _set(AuthStatus.signedOut);
    });
    ref.onDispose(ended.cancel);
    unawaited(_restore());
    return const AuthState(AuthStatus.restoring);
  }

  /// Checks again for a saved session, after that failed.
  Future<void> retryRestore() {
    _set(AuthStatus.restoring);
    return _restore();
  }

  Future<void> _restore() async {
    try {
      final session = await _repository.restoreSession();
      _set(
        session == null ? AuthStatus.signedOut : AuthStatus.signedIn,
        session: session,
      );
    } on SignInException catch (error) {
      if (error.failure == SignInFailure.unavailable) {
        _set(AuthStatus.restoreFailed);
      } else {
        await _refuse(error.failure);
      }
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    _set(AuthStatus.signingIn);
    try {
      final session = await _repository.signIn(
        email: email,
        password: password,
      );
      _set(AuthStatus.signedIn, session: session);
    } on SignInException catch (error) {
      await _refuse(error.failure);
    }
  }

  Future<void> signOut() async {
    await _endSession();
    _set(AuthStatus.signedOut);
  }

  /// Ends any session the server opened before the account was refused.
  Future<void> _refuse(SignInFailure failure) async {
    await _endSession();
    _set(AuthStatus.signedOut, failure: failure);
  }

  Future<void> _endSession() async {
    try {
      await _repository.signOut();
    } catch (error) {
      // The device has forgotten the session even if the server was not told.
      debugPrint('Sign-out failed: $error');
    }
  }

  void _set(
    AuthStatus status, {
    AdminSession? session,
    SignInFailure? failure,
  }) {
    if (!ref.mounted) return;
    state = AuthState(status, session: session, failure: failure);
  }
}
