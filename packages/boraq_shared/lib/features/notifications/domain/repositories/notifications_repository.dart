import '../../../../core/session/admin_notification.dart';

abstract interface class NotificationsRepository {
  /// The latest notifications of the signed-in user, newest first.
  Future<List<AdminNotification>> loadNotifications();

  /// Emits when the signed-in user may have new notifications to load.
  Stream<void> watchArrivals();

  Future<void> markRead(String notificationId);

  Future<void> markAllRead();
}
