import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/session/admin_notification.dart';
import '../../../../core/time/syria_time.dart';
import '../../domain/repositories/notifications_repository.dart';

/// The access rules show each user only their own notifications.
class SupabaseNotificationsRepository implements NotificationsRepository {
  const SupabaseNotificationsRepository(this._client);

  static const _limit = 100;

  final SupabaseClient _client;

  @override
  Future<List<AdminNotification>> loadNotifications() async {
    final rows = await _client
        .from('notifications')
        .select('id,title,content,is_read,created_at')
        .order('created_at', ascending: false)
        .limit(_limit);
    return [
      for (final row in rows)
        AdminNotification(
          id: row['id'] as String,
          title: row['title'] as String,
          content: row['content'] as String,
          isRead: row['is_read'] as bool,
          createdAt: SyriaTime.parse(row['created_at'] as String),
        ),
    ];
  }

  @override
  Stream<void> watchArrivals() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return const Stream.empty();
    late final RealtimeChannel channel;
    late final StreamController<void> arrivals;
    arrivals = StreamController(
      onListen: () => channel = _client
          .channel('notifications-$userId')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'notifications',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId,
            ),
            callback: (_) => arrivals.add(null),
          )
          .subscribe((status, error) {
            // Some may have arrived before connecting, or while offline.
            if (status == RealtimeSubscribeStatus.subscribed) {
              arrivals.add(null);
            } else if (error != null) {
              // The client keeps trying; until then, screens load as before.
              debugPrint('Watching notifications failed: $error');
            }
          }),
      onCancel: () => _client.removeChannel(channel),
    );
    return arrivals.stream;
  }

  @override
  Future<void> markRead(String notificationId) => _client
      .from('notifications')
      .update({'is_read': true})
      .eq('id', notificationId);

  @override
  Future<void> markAllRead() => _client
      .from('notifications')
      .update({'is_read': true})
      .eq('is_read', false);
}
