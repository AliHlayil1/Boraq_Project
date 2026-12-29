import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/navigation/admin_destination.dart';
import 'package:boraq_shared/core/navigation/search_query.dart';

import '../data/buses_repository_provider.dart';
import '../domain/entities/bus.dart';
import '../domain/entities/bus_draft.dart';
import '../domain/use_cases/save_bus.dart';

/// The status shown in the table, or null for all of them.
final busStatusFilterProvider =
    NotifierProvider.autoDispose<BusStatusFilter, BusStatus?>(
      BusStatusFilter.new,
    );

class BusStatusFilter extends Notifier<BusStatus?> {
  @override
  BusStatus? build() => null;

  void show(BusStatus? status) => state = status;
}

final busFleetProvider =
    AsyncNotifierProvider.autoDispose<BusFleetController, BusFleet>(
      BusFleetController.new,
    );

class BusFleetController extends AsyncNotifier<BusFleet> {
  @override
  Future<BusFleet> build() => ref.watch(busesRepositoryProvider).loadBuses();

  /// Adds a bus, or updates [bus] when given.
  Future<void> save(BusDraft draft, {Bus? bus}) async {
    await SaveBus(ref.read(busesRepositoryProvider))(draft, bus: bus);
    if (!ref.mounted) return;
    // A new bus must not be hidden by an earlier filter.
    if (bus == null) ref.read(busStatusFilterProvider.notifier).show(null);
    ref.invalidateSelf();
    try {
      await future;
    } catch (_) {
      // The bus was saved; the screen itself shows that loading failed.
    }
  }
}

/// The buses left by the filter and the search.
final visibleBusesProvider = Provider.autoDispose<List<Bus>>((ref) {
  final buses = ref.watch(busFleetProvider).value?.buses ?? const <Bus>[];
  final status = ref.watch(busStatusFilterProvider);
  final query = ref.watch(searchQueryProvider(AdminDestination.buses));
  return [
    for (final bus in buses)
      if ((status == null || bus.status == status) && bus.matches(query)) bus,
  ];
});
