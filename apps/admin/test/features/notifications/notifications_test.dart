import 'dart:async';

import 'package:boraq_shared/core/session/admin_notification.dart';
import 'package:boraq_shared/features/notifications/data/repositories/demo_notifications_repository.dart';
import 'package:boraq_shared/features/notifications/data/repositories/supabase_notifications_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_test_support/fake_auth_repository.dart';
import 'package:boraq_test_support/fake_supabase.dart';
import 'package:boraq_test_support/load_fonts.dart';
import 'package:boraq_test_support/pump_screen.dart';

import '../../support/test_app.dart';

class _TestNotifications extends DemoNotificationsRepository {
  _TestNotifications({this.failsToLoad = false, this.isEmpty = false});

  final bool failsToLoad;
  final bool isEmpty;
  var failsToSave = false;
  var loads = 0;
  final arrived = <AdminNotification>[];
  late final arrivals = StreamController<void>.broadcast();

  @override
  Stream<void> watchArrivals() => arrivals.stream;

  void receive(String title) {
    arrived.add(
      AdminNotification(
        id: title,
        title: title,
        content: 'الحجز #BRQ-12 لرحلة دمشق – حلب، عدد المسافرين: 2.',
        isRead: false,
        createdAt: DateTime(2026, 12, 29, 10),
      ),
    );
    arrivals.add(null);
  }

  @override
  Future<List<AdminNotification>> loadNotifications() async {
    loads++;
    if (failsToLoad) throw StateError('offline');
    return [...arrived, if (!isEmpty) ...await super.loadNotifications()];
  }

  @override
  Future<void> markAllRead() async {
    if (failsToSave) throw StateError('offline');
    return super.markAllRead();
  }
}

void main() {
  setUpAll(loadAppFonts);

  test('notifications are read newest first and marked', () async {
    final server = FakeSupabase({
      'notifications': [
        {
          'id': 'n',
          'title': 'عنوان',
          'content': 'نص',
          'is_read': false,
          'created_at': '2026-12-25T21:30:00Z',
        },
      ],
    });
    final repository = SupabaseNotificationsRepository(server.client);
    final loaded = (await repository.loadNotifications()).single;
    expect(loaded.isRead, isFalse);
    expect(loaded.createdAt, DateTime(2026, 12, 26, 0, 30));
    expect(
      server.requestTo('notifications').url.queryParameters['order'],
      startsWith('created_at.desc'),
    );
    await repository.markRead('n');
    expect(server.requestTo('notifications').body, '{"is_read":true}');
    expect(server.requestTo('notifications').url.queryParameters['id'], 'eq.n');
    await repository.markAllRead();
    expect(
      server.requestTo('notifications').url.queryParameters['is_read'],
      'eq.false',
    );
  });

  testWidgets('marking updates the list and the badges', (tester) async {
    await tester.openScreen(testApp(), 'الإشعارات');
    expect(find.byTooltip('الإشعارات (2 غير مقروءة)'), findsOneWidget);
    await tester.tapKey('mark-read-1');
    expect(find.byTooltip('الإشعارات (1 غير مقروءة)'), findsOneWidget);
    await tester.tapKey('read-filter-unread');
    expect(find.text('إشعار تجريبي ثانٍ'), findsOneWidget);
    expect(find.text('إشعار تجريبي أول'), findsNothing);
    await tester.tapKey('mark-all-read');
    expect(find.text('لا توجد إشعارات مطابقة'), findsOneWidget);
    expect(find.byTooltip('الإشعارات (0 غير مقروءة)'), findsOneWidget);
  });

  testWidgets('one that arrives appears without reloading the screen', (
    tester,
  ) async {
    final notifications = _TestNotifications(isEmpty: true);
    await tester.openScreen(testApp(notifications: notifications), 'الحافلات');
    expect(find.byTooltip('الإشعارات (0 غير مقروءة)'), findsOneWidget);
    notifications.receive('حجز جديد');
    await tester.pumpAndSettle();
    expect(find.byTooltip('الإشعارات (1 غير مقروءة)'), findsOneWidget);

    await tester.goTo('الإشعارات');
    notifications.receive('طلب إلغاء حجز');
    // The list stays while the new ones load.
    await tester.pump();
    expect(find.text('حجز جديد'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('طلب إلغاء حجز'), findsOneWidget);
  });

  testWidgets('nothing is watched after signing out', (tester) async {
    final notifications = _TestNotifications();
    await tester.openScreen(testApp(notifications: notifications), 'الحافلات');
    expect(notifications.arrivals.hasListener, isTrue);
    await tester.tap(find.text('تسجيل الخروج').first);
    await tester.pumpAndSettle();
    expect(notifications.arrivals.hasListener, isFalse);
  });

  testWidgets('a failure to mark is reported', (tester) async {
    final notifications = _TestNotifications()..failsToSave = true;
    await tester.openScreen(testApp(notifications: notifications), 'الإشعارات');
    await tester.tapKey('mark-all-read');
    expect(find.textContaining('تعذّر حفظ التغيير'), findsOneWidget);
  });

  testWidgets('other screens work without them', (tester) async {
    await tester.openScreen(
      testApp(notifications: _TestNotifications(failsToLoad: true)),
      'الحافلات',
    );
    expect(find.text('إدارة الحافلات'), findsOneWidget);
    await tester.goTo('الإشعارات');
    expect(find.text('إعادة المحاولة'), findsOneWidget);
  });

  testWidgets('nothing is loaded before signing in', (tester) async {
    final notifications = _TestNotifications(isEmpty: true);
    await tester.pumpWidget(
      testApp(
        auth: FakeAuthRepository.signedOut(),
        notifications: notifications,
      ),
    );
    await tester.pumpAndSettle();
    expect(notifications.loads, 0);
  });

  testWidgets('says so when there are none', (tester) async {
    await tester.openScreen(
      testApp(notifications: _TestNotifications(isEmpty: true)),
      'الإشعارات',
    );
    expect(find.text('لا توجد إشعارات'), findsOneWidget);
  });

  // An overflow raises a FlutterError, which fails the test.
  for (final width in [320.0, 390.0, 1280.0]) {
    testWidgets('fits at ${width.toInt()}px', (tester) async {
      await tester.openScreen(testApp(), 'الإشعارات', size: Size(width, 900));
      expect(find.byKey(const ValueKey('mark-all-read')), findsOneWidget);
    });
  }
}
