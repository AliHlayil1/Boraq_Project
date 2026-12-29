import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_badge.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';

import '../../domain/assigned_trip.dart';
import '../assistant_providers.dart';
import '../assistant_router.dart';
import 'passenger_tile.dart';

/// How many passengers boarded, the first few of them, and the way to the rest.
class PassengersCard extends ConsumerWidget {
  const PassengersCard({super.key, required this.trip});

  static const _shown = 3;

  final AssignedTrip trip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final passengers = ref.watch(tripPassengersProvider(trip.id));
    return BoraqCard(
      padding: const EdgeInsets.all(BoraqSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            children: [
              const Expanded(child: BoraqSectionTitle(title: 'الركاب')),
              if (passengers.value case final passengers?)
                BoardedBadge(passengers: passengers),
            ],
          ),
          ...switch (passengers) {
            AsyncValue(:final value?) when !passengers.hasError => [
              if (value.isEmpty)
                Text(
                  'لا توجد حجوزات مؤكدة على هذه الرحلة بعد.',
                  style: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
                )
              else ...[
                LinearProgressIndicator(
                  value: boardedCount(value) / value.length,
                  minHeight: 6,
                  borderRadius: BoraqRadius.pill,
                  backgroundColor: BoraqColors.surfaceContainer,
                  color: BoraqColors.accent,
                ),
                for (final passenger in value.take(_shown))
                  PassengerTile(passenger: passenger),
                OutlinedButton.icon(
                  key: const ValueKey('all-passengers'),
                  onPressed: () =>
                      context.push(AssistantPaths.passengers(trip.id)),
                  icon: const Icon(Icons.groups_outlined, size: 20),
                  label: Text('عرض كل الركاب (${value.length})'),
                ),
              ],
            ],
            AsyncError() => [
              Text(
                'تعذّر تحميل الركاب.',
                style: BoraqText.bodyMd.on(BoraqColors.error),
              ),
              OutlinedButton(
                onPressed: () =>
                    ref.invalidate(tripPassengersProvider(trip.id)),
                child: const Text('إعادة المحاولة'),
              ),
            ],
            _ => const [LinearProgressIndicator()],
          },
          if (trip.acceptsPassengers) ScanButton(tripId: trip.id),
        ],
      ),
    );
  }
}

int boardedCount(List<TripPassenger> passengers) =>
    passengers.where((passenger) => passenger.isBoarded).length;

class BoardedBadge extends StatelessWidget {
  const BoardedBadge({super.key, required this.passengers});

  final List<TripPassenger> passengers;

  @override
  Widget build(BuildContext context) {
    final boarded = boardedCount(passengers);
    return BoraqBadge(
      label: 'صعد $boarded من ${passengers.length}',
      tone: passengers.isNotEmpty && boarded == passengers.length
          ? BoraqTone.success
          : BoraqTone.info,
    );
  }
}

class ScanButton extends StatelessWidget {
  const ScanButton({super.key, required this.tripId});

  final String tripId;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      key: const ValueKey('scan-ticket'),
      onPressed: () => context.push(AssistantPaths.scan(tripId)),
      icon: const Icon(Icons.qr_code_scanner, size: 20),
      label: const Text('مسح تذكرة'),
    );
  }
}
