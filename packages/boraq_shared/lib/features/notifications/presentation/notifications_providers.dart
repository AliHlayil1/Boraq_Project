import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/reload_after_change.dart';
import '../../../core/navigation/admin_destination.dart';
import '../../../core/navigation/search_query.dart';
import '../../../core/session/admin_notification.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/notifications_repository_provider.dart';

/// Counts the times new notifications may have arrived while signed in.
final _arrivalsProvider = NotifierProvider.autoDispose<_Arrivals, int>(
  _Arrivals.new,
);

class _Arrivals extends Notifier<int> {
  @override
  int build() {
    final arrivals = ref
        .watch(notificationsRepositoryProvider)
        .watchArrivals()
        .listen((_) => state++);
    ref.onDispose(arrivals.cancel);
    return 0;
  }
}

/// The signed-in user's notifications, also for the badges around every screen.
final notificationsProvider =
    AsyncNotifierProvider<NotificationsController, List<AdminNotification>>(
      NotificationsController.new,
    );

class NotificationsController extends AsyncNotifier<List<AdminNotification>>
    with ReloadAfterChange {
  @override
  Future<List<AdminNotification>> build() async {
    // Another user must never see them.
    final isSignedIn = ref.watch(
      sessionProvider.select((session) => session != null),
    );
    if (!isSignedIn) return const [];
    ref.listen(_arrivalsProvider, (_, _) => reload());
    return ref.watch(notificationsRepositoryProvider).loadNotifications();
  }

  Future<void> markRead(AdminNotification notification) => change(
    () => ref.read(notificationsRepositoryProvider).markRead(notification.id),
  );

  Future<void> markAllRead() =>
      change(ref.read(notificationsRepositoryProvider).markAllRead);
}

enum ReadStatus { unread, read }

/// Which notifications are listed, or null for all of them.
final readFilterProvider =
    NotifierProvider.autoDispose<ReadFilter, ReadStatus?>(ReadFilter.new);

class ReadFilter extends Notifier<ReadStatus?> {
  @override
  ReadStatus? build() => null;

  void show(ReadStatus? status) => state = status;
}

final visibleNotificationsProvider =
    Provider.autoDispose<List<AdminNotification>>((ref) {
      final status = ref.watch(readFilterProvider);
      final query = ref.watch(
        searchQueryProvider(AdminDestination.notifications),
      );
      return [
        for (final notification
            in ref.watch(notificationsProvider).value ??
                const <AdminNotification>[])
          if ((status == null ||
                  notification.isRead == (status == ReadStatus.read)) &&
              notification.matches(query))
            notification,
      ];
    });
