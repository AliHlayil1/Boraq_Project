import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/session/admin_session.dart';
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

class AuthController extends ChangeNotifier {
  AuthController(this._repository) {
    _sessionEnded = _repository.sessionEnded.listen((_) {
      if (_status == AuthStatus.signedIn) _set(AuthStatus.signedOut);
    });
  }

  final AuthRepository _repository;
  late final StreamSubscription<void> _sessionEnded;

  var _status = AuthStatus.restoring;
  AdminSession? _session;
  SignInFailure? _failure;
  var _isDisposed = false;

  AuthStatus get status => _status;

  /// Set only while signed in.
  AdminSession? get session => _session;

  /// Why the last attempt to sign in was refused.
  SignInFailure? get failure => _failure;

  Future<void> restore() async {
    _set(AuthStatus.restoring);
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
    if (_isDisposed) return;
    _status = status;
    _session = session;
    _failure = failure;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _sessionEnded.cancel();
    super.dispose();
  }
}
