import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_logo_mark.dart';
import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';
import 'package:boraq_shared/features/notifications/presentation/notifications_providers.dart';

import '../domain/customer_trip.dart';
import 'customer_providers.dart';
import 'customer_router.dart';
import 'widgets/booking_card.dart';
import 'widgets/search_form.dart';
import 'widgets/trip_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const _tripsShown = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    final today = DateTime(now.year, now.month, now.day);
    final todaySearch = (
      origin: null,
      destination: null,
      day: today,
      companyId: null,
    );
    final next = upcomingBookings(
      ref.watch(customerBookingsProvider).value ?? const [],
      now,
    ).firstOrNull;
    final companies = ref.watch(companiesProvider).value ?? const [];
    void search(TripSearch search) =>
        context.push(CustomerPaths.search(search));

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref
            ..invalidate(companiesProvider)
            ..invalidate(tripSearchProvider)
            ..invalidate(notificationsProvider);
          await ref.read(customerBookingsProvider.notifier).reload();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                children: [
                  const Positioned.fill(
                    bottom: 80,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: BoraqColors.primary,
                        borderRadius: BorderRadius.vertical(
                          bottom: Radius.circular(20),
                        ),
                      ),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.all(BoraqSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: BoraqSpacing.md,
                        children: [
                          const _Header(),
                          BoraqCard(
                            padding: const EdgeInsets.all(BoraqSpacing.md),
                            child: SearchForm(
                              initial: todaySearch,
                              onSearch: search,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: BoraqSpacing.md,
                  children: [
                    if (next != null) ...[
                      _SectionHeader(
                        title: 'رحلتك القادمة',
                        action: 'عرض الكل',
                        onPressed: () => context.go(CustomerPaths.bookings),
                      ),
                      BookingCard(booking: next),
                    ],
                    _SectionHeader(
                      title: 'رحلات متاحة اليوم',
                      action: 'تصفح كل الرحلات',
                      onPressed: () => search((
                        origin: null,
                        destination: null,
                        day: null,
                        companyId: null,
                      )),
                    ),
                    BoraqAsyncView(
                      value: ref.watch(tripSearchProvider(todaySearch)),
                      onRetry: () => ref.invalidate(tripSearchProvider),
                      builder: (trips) => trips.isEmpty
                          ? const BoraqCard(
                              padding: EdgeInsets.zero,
                              child: BoraqEmptyState(
                                icon: Icons.directions_bus_outlined,
                                title: 'لا توجد رحلات أخرى اليوم',
                                message: 'تصفح كل الرحلات أو اختر يوماً آخر.',
                              ),
                            )
                          : Column(
                              spacing: 12,
                              children: [
                                for (final trip in trips.take(_tripsShown))
                                  TripCard(trip: trip),
                              ],
                            ),
                    ),
                    if (companies.isNotEmpty) ...[
                      const BoraqSectionTitle(title: 'شركات النقل'),
                      BoraqCard(
                        padding: EdgeInsets.zero,
                        child: Material(
                          type: MaterialType.transparency,
                          child: Column(
                            children: [
                              for (final (index, company)
                                  in companies.indexed) ...[
                                if (index > 0) const Divider(),
                                ListTile(
                                  key: ValueKey('company-${company.id}'),
                                  leading: const Icon(
                                    Icons.business_outlined,
                                    color: BoraqColors.primary,
                                  ),
                                  title: Text(
                                    company.name,
                                    style: BoraqText.labelLg.on(
                                      BoraqColors.onSurface,
                                    ),
                                  ),
                                  subtitle: switch (company.city) {
                                    null => null,
                                    final city => Text(city),
                                  },
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: () => search((
                                    origin: null,
                                    destination: null,
                                    day: null,
                                    companyId: company.id,
                                  )),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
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

class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final unread = (ref.watch(notificationsProvider).value ?? const [])
        .where((notification) => !notification.isRead)
        .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: BoraqSpacing.sm,
      children: [
        Row(
          spacing: 12,
          children: [
            const BoraqLogoMark(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'بُراق | BORAQ',
                    style: BoraqText.titleLg.on(BoraqColors.onPrimary),
                  ),
                  Text(
                    'سافر بثقة بين المحافظات',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BoraqText.bodySm.on(BoraqColors.accentContainer),
                  ),
                ],
              ),
            ),
            if (session != null)
              IconButton(
                key: const ValueKey('open-notifications'),
                tooltip: unread == 0
                    ? 'الإشعارات'
                    : 'الإشعارات، غير المقروءة: $unread',
                onPressed: () => context.push(CustomerPaths.notifications),
                icon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text('$unread'),
                  child: const Icon(
                    Icons.notifications_outlined,
                    color: BoraqColors.onPrimary,
                  ),
                ),
              ),
          ],
        ),
        Text(
          session == null
              ? 'أهلاً بك في بُراق'
              : 'أهلاً بك، ${session.userFirstName}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: BoraqText.bodyMd.on(BoraqColors.accentContainer),
        ),
        Text(
          'إلى أين وجهتك القادمة؟',
          style: BoraqText.headlineLg.on(BoraqColors.onPrimary),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.action,
    required this.onPressed,
  });

  final String title;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: BoraqSectionTitle(title: title)),
      TextButton(onPressed: onPressed, child: Text(action)),
    ],
  );
}
