import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/session/admin_notification.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_badge.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_icon_tile.dart';
import 'package:boraq_shared/core/widgets/boraq_mobile_page.dart';
import 'package:boraq_shared/core/widgets/boraq_notice.dart';
import 'package:boraq_shared/features/notifications/presentation/notifications_providers.dart';

class CustomerNotificationsScreen extends ConsumerStatefulWidget {
  const CustomerNotificationsScreen({super.key});

  @override
  ConsumerState<CustomerNotificationsScreen> createState() =>
      _CustomerNotificationsScreenState();
}

class _CustomerNotificationsScreenState
    extends ConsumerState<CustomerNotificationsScreen> {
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
    return BoraqMobilePage(
      title: 'الإشعارات',
      onRefresh: () => ref.read(notificationsProvider.notifier).reload(),
      children: [
        BoraqAsyncView(
          value: ref.watch(notificationsProvider),
          onRetry: () => ref.invalidate(notificationsProvider),
          builder: _content,
        ),
      ],
    );
  }

  Widget _content(List<AdminNotification> notifications) {
    if (notifications.isEmpty) {
      return const BoraqEmptyState(
        icon: Icons.notifications_none_outlined,
        title: 'لا توجد إشعارات',
        message: 'تصلك هنا إشعارات حجوزاتك ورحلاتك.',
      );
    }
    final controller = ref.read(notificationsProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.md,
      children: [
        if (notifications.any((notification) => !notification.isRead))
          OutlinedButton.icon(
            key: const ValueKey('mark-all-read'),
            onPressed: () => _change(controller.markAllRead),
            icon: const Icon(Icons.done_all, size: 18),
            label: const Text('تحديد الكل كمقروء'),
          ),
        BoraqCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, notification) in notifications.indexed) ...[
                if (index > 0) const Divider(),
                _NotificationTile(
                  key: ValueKey('notification-${notification.id}'),
                  notification: notification,
                  onTap: notification.isRead
                      ? null
                      : () => _change(() => controller.markRead(notification)),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    super.key,
    required this.notification,
    required this.onTap,
  });

  final AdminNotification notification;

  /// Marks it read; null once it is.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isRead = notification.isRead;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(BoraqSpacing.md),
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
                    if (!isRead)
                      const BoraqBadge(label: 'جديد', tone: BoraqTone.info),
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
            ],
          ),
        ),
      ),
    );
  }
}
