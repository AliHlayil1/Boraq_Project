import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_avatar.dart';
import 'package:boraq_shared/core/widgets/boraq_badge.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_route_label.dart';
import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';
import 'package:boraq_shared/features/trips/presentation/widgets/trip_status_badge.dart';

import '../domain/assigned_trip.dart';
import 'assistant_providers.dart';
import 'assistant_router.dart';
import 'widgets/passengers_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    // For the moment between signing out and leaving this page.
    if (session == null) return const SizedBox.shrink();
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Row(
          spacing: 12,
          children: [
            BoraqAvatar(initials: session.userInitials, size: 40),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BoraqText.titleMd.on(BoraqColors.onSurface),
                  ),
                  Text(
                    '${session.role.label} • ${session.companyName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => refreshTrips(ref),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(BoraqSpacing.md),
          child: BoraqAsyncView(
            value: ref.watch(assignedTripsProvider),
            onRetry: () => ref.invalidate(assignedTripsProvider),
            builder: _Trips.new,
          ),
        ),
      ),
    );
  }
}

class _Trips extends StatelessWidget {
  const _Trips(this.trips);

  final AssignedTrips trips;

  @override
  Widget build(BuildContext context) {
    final muted = BoraqText.bodySm.on(BoraqColors.onSurfaceVariant);
    final current = trips.current;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.md,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: BoraqSpacing.sm,
          children: [
            Text(BoraqFormat.longDate(trips.generatedAt), style: muted),
            Text(
              trips.todayCount == 0
                  ? 'لا رحلات اليوم'
                  : '${BoraqFormat.trips(trips.todayCount)} اليوم',
              style: BoraqText.labelMd.on(BoraqColors.onSurface),
            ),
          ],
        ),
        if (trips.isDemo)
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: BoraqBadge(label: 'بيانات تجريبية', tone: BoraqTone.warning),
          ),
        if (current == null)
          const BoraqCard(
            padding: EdgeInsets.zero,
            child: BoraqEmptyState(
              icon: Icons.route_outlined,
              title: 'لا توجد رحلات قادمة',
              message: 'تظهر هنا الرحلات التي تسندها إليك إدارة شركتك.',
            ),
          )
        else
          _CurrentTripCard(trip: current),
        if (trips.upcoming case final upcoming when upcoming.isNotEmpty) ...[
          const BoraqSectionTitle(title: 'الرحلات القادمة'),
          for (final trip in upcoming) _TripCard(trip: trip),
        ],
        if (trips.past case final past when past.isNotEmpty) ...[
          const BoraqSectionTitle(title: 'الرحلات السابقة'),
          for (final trip in past) _TripCard(trip: trip),
        ],
      ],
    );
  }
}

/// The dark card with the trip to work on.
class _CurrentTripCard extends ConsumerWidget {
  const _CurrentTripCard({required this.trip});

  final AssignedTrip trip;

  static String _duration(Duration duration) {
    final minutes = duration.inMinutes % 60;
    return [
      if (duration.inHours > 0) '${duration.inHours} س',
      if (minutes > 0) '$minutes د',
    ].join(' ');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final passengers = ref.watch(tripPassengersProvider(trip.id)).value;
    const caption = BoraqColors.outlineVariant;
    Widget fact(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: BoraqText.bodySm.on(caption)),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: BoraqText.labelLg.on(BoraqColors.onPrimary),
          ),
        ],
      ),
    );
    Widget city(String label, String name, CrossAxisAlignment side) => Expanded(
      child: Column(
        crossAxisAlignment: side,
        children: [
          Text(label, style: BoraqText.bodySm.on(caption)),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: BoraqText.headlineMd.on(BoraqColors.onPrimary),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.all(BoraqSpacing.md),
      decoration: const BoxDecoration(
        color: BoraqColors.primary,
        borderRadius: BoraqRadius.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: BoraqSpacing.md,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TripStatusBadge(status: trip.status),
              Text(
                trip.reference,
                textDirection: TextDirection.ltr,
                style: BoraqText.monoMd.on(BoraqColors.onPrimary),
              ),
            ],
          ),
          Row(
            spacing: BoraqSpacing.sm,
            children: [
              city('نقطة الانطلاق', trip.origin, CrossAxisAlignment.start),
              Column(
                children: [
                  const Icon(
                    Icons.arrow_forward,
                    size: 20,
                    color: BoraqColors.onPrimary,
                  ),
                  Text(
                    _duration(trip.arrivalAt.difference(trip.departureAt)),
                    style: BoraqText.bodySm.on(caption),
                  ),
                ],
              ),
              city('الوجهة', trip.destination, CrossAxisAlignment.end),
            ],
          ),
          Divider(color: BoraqColors.onPrimary.withValues(alpha: .2)),
          Row(
            spacing: BoraqSpacing.sm,
            children: [
              fact('الانطلاق', BoraqFormat.time(trip.departureAt)),
              fact('الوصول', BoraqFormat.time(trip.arrivalAt)),
              fact(
                'صعد من الركاب',
                passengers == null
                    ? '—'
                    : BoraqFormat.ltr(
                        '${boardedCount(passengers)} / ${passengers.length}',
                      ),
              ),
            ],
          ),
          Row(
            spacing: BoraqSpacing.sm,
            children: [
              fact('التاريخ', BoraqFormat.date(trip.departureAt)),
              Expanded(
                flex: 2,
                child: Row(children: [fact('السائق', trip.driver.name)]),
              ),
            ],
          ),
          FilledButton.icon(
            key: const ValueKey('open-current-trip'),
            onPressed: () => context.go(AssistantPaths.currentTrip),
            style: FilledButton.styleFrom(
              backgroundColor: BoraqColors.accent,
              foregroundColor: BoraqColors.onAccent,
            ),
            icon: const Icon(Icons.tune, size: 20),
            label: const Text('إدارة وتفاصيل الرحلة'),
          ),
        ],
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({required this.trip});

  final AssignedTrip trip;

  @override
  Widget build(BuildContext context) {
    return BoraqCard(
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: ValueKey('trip-${trip.reference}'),
          borderRadius: BoraqRadius.card,
          onTap: () => context.push(AssistantPaths.trip(trip.id)),
          child: Padding(
            padding: const EdgeInsets.all(BoraqSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: BoraqSpacing.sm,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      trip.reference,
                      textDirection: TextDirection.ltr,
                      style: BoraqText.monoMd.on(BoraqColors.onSurface),
                    ),
                    TripStatusBadge(status: trip.status),
                  ],
                ),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: BoraqSpacing.sm,
                  children: [
                    BoraqRouteLabel(
                      origin: trip.origin,
                      destination: trip.destination,
                    ),
                    Text(
                      BoraqFormat.dateAndTime(trip.departureAt),
                      style: BoraqText.labelLg.on(BoraqColors.onSurface),
                    ),
                  ],
                ),
                const Divider(),
                Text(
                  'حافلة ${trip.busPlate} • السائق: ${trip.driver.name}',
                  style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
