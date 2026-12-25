import '../../../../core/session/admin_session.dart';
import '../../domain/repositories/auth_repository.dart';

/// A sample administrator for the demo app, already signed in.
class DemoAuthRepository implements AuthRepository {
  static const session = AdminSession(
    companyName: 'شركة الشام للنقل البري',
    companyCity: 'دمشق',
    userName: 'أحمد المنصور',
    role: AdminRole.companyAdmin,
    unreadNotifications: 4,
    latestNotifications: [
      AdminNotification(
        title: 'تم استلام حجز جديد #BRQ-9421',
        detail: 'منذ 5 دقائق • دمشق – حلب',
      ),
      AdminNotification(
        title: 'اكتمال مقاعد رحلة 14:30',
        detail: 'منذ 22 دقيقة • حمص – اللاذقية',
      ),
    ],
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
  Stream<void> get sessionEnded => const Stream.empty();
}
