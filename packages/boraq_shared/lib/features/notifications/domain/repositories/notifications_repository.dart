import '../../../../core/session/admin_notification.dart';

abstract interface class NotificationsRepository {
  /// The latest notifications of the signed-in user, newest first.
  Future<List<AdminNotification>> loadNotifications();

  Future<void> markRead(String notificationId);

  Future<void> markAllRead();
}
