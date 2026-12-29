import '../../../../core/session/admin_notification.dart';
import '../../domain/repositories/notifications_repository.dart';

/// Keeps sample notifications in memory for the demo app.
class DemoNotificationsRepository implements NotificationsRepository {
  DemoNotificationsRepository({DateTime Function()? clock})
    : _start = (clock ?? DateTime.now)();

  final DateTime _start;
  late List<AdminNotification> _notifications = [
    _sample('1', 'إشعار تجريبي أول', const Duration(minutes: 5)),
    _sample('2', 'إشعار تجريبي ثانٍ', const Duration(minutes: 22)),
    _sample('3', 'إشعار تجريبي مقروء', const Duration(days: 1), isRead: true),
  ];

  AdminNotification _sample(
    String id,
    String title,
    Duration age, {
    bool isRead = false,
  }) => AdminNotification(
    id: id,
    title: title,
    content: 'مثال على شكل الإشعار داخل اللوحة.',
    isRead: isRead,
    createdAt: _start.subtract(age),
  );

  @override
  Future<List<AdminNotification>> loadNotifications() async => _notifications;

  @override
  Stream<void> watchArrivals() => const Stream.empty();

  @override
  Future<void> markRead(String notificationId) async =>
      _markWhere((notification) => notification.id == notificationId);

  @override
  Future<void> markAllRead() async => _markWhere((_) => true);

  void _markWhere(bool Function(AdminNotification notification) test) =>
      _notifications = [
        for (final notification in _notifications)
          if (test(notification))
            AdminNotification(
              id: notification.id,
              title: notification.title,
              content: notification.content,
              isRead: true,
              createdAt: notification.createdAt,
            )
          else
            notification,
      ];
}
