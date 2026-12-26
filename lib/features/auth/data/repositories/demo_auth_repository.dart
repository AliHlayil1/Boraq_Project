import '../../../../core/session/admin_session.dart';
import '../../domain/repositories/auth_repository.dart';

/// A sample administrator for the demo app, already signed in.
class DemoAuthRepository implements AuthRepository {
  static const session = AdminSession(
    companyName: 'شركة الشام للنقل البري',
    companyCity: 'دمشق',
    userName: 'أحمد المنصور',
    role: AdminRole.companyAdmin,
  );

  @override
  Future<AdminSession?> restoreSession() async => session;

  @override
  Future<AdminSession> signIn({
    required String email,
    required String password,
  }) async => session;

  @override
  Future<void> signOut() async {}

  @override
  Future<void> updateProfile({
    required String name,
    required String? phone,
  }) async {}

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {}

  @override
  Stream<void> get sessionEnded => const Stream.empty();
}
