import 'dart:async';

import 'package:boraq_project/core/session/admin_session.dart';
import 'package:boraq_project/features/auth/data/repositories/demo_auth_repository.dart';
import 'package:boraq_project/features/auth/domain/repositories/auth_repository.dart';

AdminSession staffSession(AdminRole role) => AdminSession(
  companyName: 'شركة الشام',
  companyCity: null,
  userName: 'ليلى حسن',
  role: role,
  unreadNotifications: 0,
  latestNotifications: const [],
);

/// Accepts the password `correct`; other behaviour is set by the fields.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.saved = DemoAuthRepository.session});

  FakeAuthRepository.signedOut() : saved = null;

  AdminSession? saved;
  AdminSession account = DemoAuthRepository.session;
  SignInFailure? restoreFailure;
  SignInFailure? signInFailure;
  var signOutCount = 0;
  final ended = StreamController<void>.broadcast(sync: true);

  @override
  Stream<void> get sessionEnded => ended.stream;

  @override
  Future<AdminSession?> restoreSession() async {
    if (restoreFailure case final failure?) throw SignInException(failure);
    return saved;
  }

  @override
  Future<AdminSession> signIn({
    required String email,
    required String password,
  }) async {
    if (signInFailure case final failure?) throw SignInException(failure);
    if (password != 'correct') {
      throw const SignInException(SignInFailure.wrongCredentials);
    }
    return account;
  }

  @override
  Future<void> signOut() async {
    signOutCount++;
    ended.add(null);
    throw StateError('offline');
  }
}
