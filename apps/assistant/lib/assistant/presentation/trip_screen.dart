import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_fact.dart';
import 'package:boraq_shared/core/widgets/boraq_mobile_page.dart';
import 'package:boraq_shared/core/widgets/boraq_notice.dart';
import 'package:boraq_shared/core/widgets/boraq_route_label.dart';
import 'package:boraq_shared/features/trips/domain/entities/trip.dart';
import 'package:boraq_shared/features/trips/presentation/widgets/trip_status_badge.dart';

import '../domain/assigned_trip.dart';
import 'assistant_providers.dart';
import 'widgets/passengers_card.dart';
import 'widgets/trip_action_sheet.dart';

/// Opens the phone's dialler; replaced in tests.
final diallerProvider = Provider<Future<bool> Function(String phone)>(
  (ref) =>
      (phone) => launchUrl(Uri(scheme: 'tel', path: phone)),
);

/// One trip with everything the assistant does on it.
class TripScreen extends ConsumerWidget {
  const TripScreen({super.key, this.tripId});

  /// Null shows the current trip, whichever that is.
  final String? tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trips = ref.watch(assignedTripsProvider);
    final loaded = trips.value;
    final trip = switch (tripId) {
      null => loaded?.current,
      final id => loaded?.byId(id),
    };
    return BoraqMobilePage(
      title: 'إدارة وتفاصيل الرحلة',
      subtitle: trip == null
          ? null
          : '${BoraqFormat.ltr(trip.reference)} • '
                '${trip.origin} ← ${trip.destination}',
      badge: trip == null ? null : TripStatusBadge(status: trip.status),
      onRefresh: () => refreshTrips(ref),
      children: trip != null && !trips.hasError
          ? [
              _Overview(trip: trip),
              PassengersCard(trip: trip),
              if (trip.status != TripStatus.cancelled) _Controls(trip: trip),
              _Itinerary(trip: trip),
              _DriverAndBus(trip: trip),
            ]
          : [
              BoraqAsyncView(
                value: trips,
                onRetry: () => ref.invalidate(assignedTripsProvider),
                builder: (_) => BoraqCard(
                  padding: EdgeInsets.zero,
                  child: BoraqEmptyState(
                    icon: Icons.route_outlined,
                    title: tripId == null
                        ? 'لا توجد رحلة حالية'
                        : 'هذه الرحلة لم تعد مسندة إليك',
                    message: 'اسحب الشاشة إلى الأسفل لتحديث رحلاتك.',
                  ),
                ),
              ),
            ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.children, this.title, this.subtitle});

  final String? title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return BoraqCard(
      padding: const EdgeInsets.all(BoraqSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          if (title case final title?)
            BoraqSectionTitle(title: title, subtitle: subtitle),
          ...children,
        ],
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.trip});

  final AssignedTrip trip;

  @override
  Widget build(BuildContext context) {
    final style = BoraqText.labelLg.on(BoraqColors.onSurface);
    return _Section(
      children: [
        BoraqRouteLabel(
          origin: trip.origin,
          destination: trip.destination,
          textStyle: BoraqText.titleLg,
        ),
        const Divider(),
        Row(
          spacing: BoraqSpacing.sm,
          children: [
            for (final (label, value) in [
              ('التاريخ', BoraqFormat.date(trip.departureAt)),
              ('الانطلاق', BoraqFormat.time(trip.departureAt)),
              ('الوصول', BoraqFormat.time(trip.arrivalAt)),
            ])
              Expanded(
                child: BoraqFact(label: label, value: value, style: style),
              ),
          ],
        ),
      ],
    );
  }
}

class _Controls extends ConsumerWidget {
  const _Controls({required this.trip});

  final AssignedTrip trip;

  Future<void> _confirm(BuildContext context, {required bool isStart}) async {
    final isDone = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      // Above the navigation bar and any message still showing.
      useRootNavigator: true,
      builder: (_) => TripActionSheet(trip: trip, isStart: isStart),
    );
    if (isDone != true || !context.mounted) return;
    showBoraqNotice(context, isStart ? 'بدأت الرحلة' : 'انتهت الرحلة');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final startedAt = trip.startedAt;
    final endedAt = trip.endedAt;
    return _Section(
      title: 'التحكم بحالة الرحلة',
      subtitle: 'يُسجَّل وقت البدء والإنهاء لحظة التأكيد.',
      children: [
        FilledButton.icon(
          key: const ValueKey('start-trip'),
          onPressed: trip.status == TripStatus.scheduled
              ? () => _confirm(context, isStart: true)
              : null,
          icon: const Icon(Icons.play_circle_outline, size: 20),
          label: Text(
            startedAt == null
                ? 'بدء الرحلة'
                : 'بدأت الرحلة ${BoraqFormat.dateAndTime(startedAt)}',
          ),
        ),
        FilledButton.icon(
          key: const ValueKey('end-trip'),
          onPressed: trip.status == TripStatus.ongoing
              ? () => _confirm(context, isStart: false)
              : null,
          style: FilledButton.styleFrom(
            backgroundColor: BoraqColors.error,
            foregroundColor: BoraqColors.onPrimary,
          ),
          icon: const Icon(Icons.stop_circle_outlined, size: 20),
          label: Text(
            endedAt == null
                ? 'إنهاء الرحلة'
                : 'انتهت الرحلة ${BoraqFormat.dateAndTime(endedAt)}',
          ),
        ),
      ],
    );
  }
}

/// Departure, the breaks on the way, and arrival.
class _Itinerary extends StatelessWidget {
  const _Itinerary({required this.trip});

  final AssignedTrip trip;

  @override
  Widget build(BuildContext context) {
    final points = [
      (
        trip.origin,
        'الانطلاق وصعود الركاب',
        BoraqFormat.time(trip.departureAt),
      ),
      for (final stop in trip.restStops)
        (stop.name, 'استراحة ${stop.duration.inMinutes} دقيقة', null),
      (trip.destination, 'الوصول', BoraqFormat.time(trip.arrivalAt)),
    ];
    return _Section(
      title: 'مسار الرحلة',
      subtitle: trip.restStops.isEmpty
          ? 'لا توجد استراحات على الطريق.'
          : 'الاستراحات للتوقف فقط، دون صعود أو نزول ركاب.',
      children: [
        for (final (index, (name, note, time)) in points.indexed)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Icon(
                index == 0
                    ? Icons.trip_origin
                    : index == points.length - 1
                    ? Icons.location_on_outlined
                    : Icons.local_cafe_outlined,
                size: 20,
                color: BoraqColors.secondary,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: BoraqText.labelLg.on(BoraqColors.onSurface),
                    ),
                    Text(
                      note,
                      style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (time != null)
                Text(time, style: BoraqText.labelLg.on(BoraqColors.onSurface)),
            ],
          ),
      ],
    );
  }
}

class _DriverAndBus extends ConsumerWidget {
  const _DriverAndBus({required this.trip});

  final AssignedTrip trip;

  Future<void> _call(BuildContext context, WidgetRef ref) async {
    var isOpened = false;
    try {
      isOpened = await ref.read(diallerProvider)(trip.driver.phone);
    } catch (error) {
      debugPrint('Opening the dialler failed: $error');
    }
    if (!isOpened && context.mounted) {
      showBoraqNotice(context, 'تعذّر فتح تطبيق الهاتف');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = BoraqText.labelLg.on(BoraqColors.onSurface);
    return _Section(
      title: 'السائق والحافلة',
      children: [
        Row(
          spacing: BoraqSpacing.sm,
          children: [
            Expanded(
              child: BoraqFact(
                label: BoraqFormat.ltr(trip.driver.phone),
                value: trip.driver.name,
                style: style,
              ),
            ),
            OutlinedButton.icon(
              key: const ValueKey('call-driver'),
              onPressed: () => _call(context, ref),
              icon: const Icon(Icons.call_outlined, size: 18),
              label: const Text('اتصال'),
            ),
          ],
        ),
        const Divider(),
        BoraqFact(
          label: 'الحافلة',
          value: '${trip.busName} • ${trip.busPlate}',
          style: style,
        ),
      ],
    );
  }
}
