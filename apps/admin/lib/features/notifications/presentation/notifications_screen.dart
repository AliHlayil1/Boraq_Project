import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/session/admin_notification.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_admin_shell.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_filter_tabs.dart';
import 'package:boraq_shared/core/widgets/boraq_icon_tile.dart';
import 'package:boraq_shared/core/widgets/boraq_notice.dart';
import 'package:boraq_shared/features/notifications/presentation/notifications_providers.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    // They were loaded when signing in, which may be long ago.
    Future.microtask(() {
      if (mounted) ref.invalidate(notificationsProvider);
    });
  }

  Future<void> _change(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      debugPrint('Marking notifications failed: $error');
      if (mounted) {
        showBoraqNotice(context, 'تعذّر حفظ التغيير، يرجى المحاولة مجدداً');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BoraqPage(
      child: BoraqAsyncView(
        value: ref.watch(notificationsProvider),
        onRetry: () => ref.invalidate(notificationsProvider),
        builder: _content,
      ),
    );
  }

  Widget _content(List<AdminNotification> all) {
    final controller = ref.read(notificationsProvider.notifier);
    final visible = ref.watch(visibleNotificationsProvider);
    return BoraqCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: BoraqSpacing.md,
              runSpacing: 12,
              children: [
                BoraqFilterTabs(
                  keyPrefix: 'read-filter',
                  values: ReadStatus.values,
                  labelOf: (status) => switch (status) {
                    ReadStatus.unread => 'غير مقروءة',
                    ReadStatus.read => 'مقروءة',
                  },
                  selected: ref.watch(readFilterProvider),
                  onChanged: ref.read(readFilterProvider.notifier).show,
                ),
                OutlinedButton.icon(
                  key: const ValueKey('mark-all-read'),
                  onPressed: all.any((notification) => !notification.isRead)
                      ? () => _change(controller.markAllRead)
                      : null,
                  icon: const Icon(Icons.done_all, size: 18),
                  label: const Text('تحديد الكل كمقروء'),
                ),
              ],
            ),
          ),
          const Divider(),
          if (all.isEmpty)
            const BoraqEmptyState(
              icon: Icons.notifications_none_outlined,
              title: 'لا توجد إشعارات',
              message: 'تظهر هنا الإشعارات الموجهة إلى حسابك.',
            )
          else if (visible.isEmpty)
            const BoraqEmptyState(
              icon: Icons.search_off,
              title: 'لا توجد إشعارات مطابقة',
              message: 'غيّر التصفية أو كلمات البحث لعرض النتائج.',
            ),
          for (final (index, notification) in visible.indexed) ...[
            if (index > 0) const Divider(),
            _NotificationTile(
              notification: notification,
              onMarkRead: () =>
                  _change(() => controller.markRead(notification)),
            ),
          ],
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.notification,
    required this.onMarkRead,
  });

  final AdminNotification notification;
  final VoidCallback onMarkRead;

  @override
  Widget build(BuildContext context) {
    final isRead = notification.isRead;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          BoraqIconTile(
            icon: isRead
                ? Icons.notifications_none_outlined
                : Icons.notifications_active_outlined,
            background: isRead
                ? BoraqColors.surfaceContainer
                : BoraqColors.secondaryContainer,
            foreground: isRead
                ? BoraqColors.onSurfaceVariant
                : BoraqColors.onSecondaryContainer,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: BoraqSpacing.xs,
              children: [
                Text(
                  BoraqFormat.isolateReferences(notification.title),
                  style: BoraqText.labelLg.on(BoraqColors.onSurface),
                ),
                Text(
                  BoraqFormat.isolateReferences(notification.content),
                  style: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
                ),
                Text(
                  BoraqFormat.dateAndTime(notification.createdAt),
                  style: BoraqText.labelMd.on(BoraqColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (!isRead)
            IconButton(
              key: ValueKey('mark-read-${notification.id}'),
              tooltip: 'تحديد كمقروء',
              onPressed: onMarkRead,
              icon: const Icon(Icons.done, size: 20),
              color: BoraqColors.secondary,
            ),
        ],
      ),
    );
  }
}
