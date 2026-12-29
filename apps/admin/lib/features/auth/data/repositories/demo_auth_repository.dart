import '../../../../core/session/admin_session.dart';
import '../../domain/repositories/auth_repository.dart';

/// A sample account for the demo apps, already signed in.
class DemoAuthRepository implements AuthRepository {
  DemoAuthRepository({this.account = session});

  final AdminSession account;

  static const session = AdminSession(
    companyName: 'شركة الشام للنقل البري',
    companyCity: 'دمشق',
    userName: 'أحمد المنصور',
    role: AdminRole.companyAdmin,
  );

  @override
  Future<AdminSession?> restoreSession() async => account;

  @override
  Future<AdminSession> signIn({
    required String email,
    required String password,
  }) async => account;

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
