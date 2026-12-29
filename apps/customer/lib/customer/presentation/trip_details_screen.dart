import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_mobile_page.dart';
import 'package:boraq_shared/core/widgets/boraq_note.dart';
import 'package:boraq_shared/core/widgets/boraq_seat_map.dart';
import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking_draft.dart';

import '../domain/customer_trip.dart';
import 'customer_providers.dart';
import 'customer_router.dart';
import 'widgets/rest_stops_card.dart';
import 'widgets/seat_legend.dart';
import 'widgets/trip_card.dart';

class TripDetailsScreen extends ConsumerWidget {
  const TripDetailsScreen({super.key, required this.tripId});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = tripDetailsProvider(tripId);
    final value = ref.watch(provider);
    final trip = value.value?.trip;
    return BoraqMobilePage(
      title: 'تفاصيل الرحلة',
      subtitle: trip == null ? null : BoraqFormat.ltr(trip.trip.reference),
      onRefresh: () =>
          ref.refresh(provider.future).then((_) {}, onError: (_) {}),
      bottom: trip == null ? null : _BookBar(trip: trip),
      children: [
        BoraqAsyncView(
          value: value,
          onRetry: () => ref.invalidate(provider),
          builder: (details) => details == null
              ? const BoraqEmptyState(
                  icon: Icons.event_busy_outlined,
                  title: 'لم تعد هذه الرحلة متاحة',
                  message: 'انطلقت أو أُلغيت أو توقف الحجز عليها.',
                )
              : _Details(details),
        ),
      ],
    );
  }
}

class _Details extends ConsumerWidget {
  const _Details(this.details);

  final TripDetails details;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = details.trip;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.md,
      children: [
        BoraqCard(
          padding: const EdgeInsets.all(BoraqSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Row(
                spacing: BoraqSpacing.sm,
                children: [
                  Expanded(
                    child: Text(
                      trip.companyName,
                      style: BoraqText.titleMd.on(BoraqColors.primary),
                    ),
                  ),
                  FreeSeatsBadge(count: trip.seats.freeCount),
                ],
              ),
              const Divider(),
              TripTimes(trip: trip),
              const Divider(),
              Text(
                BoraqFormat.longDate(trip.trip.departureAt),
                style: BoraqText.labelLg.on(BoraqColors.onSurface),
              ),
            ],
          ),
        ),
        BoraqCard(
          padding: const EdgeInsets.all(BoraqSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              const BoraqSectionTitle(title: 'معلومات الحافلة والرحلة'),
              FactLine(label: 'الحافلة', value: trip.busName),
              FactLine(label: 'رقم اللوحة', value: trip.busPlate),
              FactLine(
                label: 'عدد المقاعد',
                value: BoraqFormat.seats(trip.seats.layout.seats.length),
              ),
              FactLine(
                label: 'الحد الأقصى للحجز الواحد',
                value: BoraqFormat.passengers(BookingDraft.maxPassengers),
              ),
            ],
          ),
        ),
        RestStopsCard(stops: details.restStops),
        BoraqCard(
          padding: const EdgeInsets.all(BoraqSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              const BoraqSectionTitle(title: 'المقاعد'),
              const SeatLegend(showsPicked: false),
              Center(
                child: BoraqSeatMap(
                  layout: trip.seats.layout,
                  taken: trip.seats.taken,
                ),
              ),
            ],
          ),
        ),
        if (ref.watch(sessionProvider) == null)
          const BoraqNote(
            text:
                'يمكنك استعراض الرحلة بحرية. يتطلب إكمال الحجز تسجيل الدخول '
                'إلى حسابك.',
          ),
      ],
    );
  }
}

class _BookBar extends ConsumerWidget {
  const _BookBar({required this.trip});

  final CustomerTrip trip;

  Future<void> _book(BuildContext context, WidgetRef ref) async {
    if (!await ensureSignedIn(context, ref) || !context.mounted) return;
    await context.push<void>(CustomerPaths.book(trip.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFull = trip.seats.freeCount == 0;
    return Row(
      spacing: BoraqSpacing.md,
      children: [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'السعر للمقعد الواحد',
                style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
              ),
              Text(
                BoraqFormat.syp(trip.priceSyp),
                style: BoraqText.titleLg.on(BoraqColors.primary),
              ),
            ],
          ),
        ),
        FilledButton(
          key: const ValueKey('book-trip'),
          onPressed: isFull ? null : () => _book(context, ref),
          child: Text(isFull ? 'اكتملت المقاعد' : 'متابعة الحجز'),
        ),
      ],
    );
  }
}
