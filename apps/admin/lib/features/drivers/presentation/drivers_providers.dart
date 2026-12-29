import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/navigation/admin_destination.dart';
import 'package:boraq_shared/core/navigation/search_query.dart';

import '../data/drivers_repository_provider.dart';
import '../domain/entities/driver.dart';
import '../domain/entities/driver_draft.dart';
import '../domain/use_cases/save_driver.dart';

/// The status shown in the table, or null for all of them.
final driverStatusFilterProvider =
    NotifierProvider.autoDispose<DriverStatusFilter, DriverStatus?>(
      DriverStatusFilter.new,
    );

class DriverStatusFilter extends Notifier<DriverStatus?> {
  @override
  DriverStatus? build() => null;

  void show(DriverStatus? status) => state = status;
}

final driverRosterProvider =
    AsyncNotifierProvider.autoDispose<DriverRosterController, DriverRoster>(
      DriverRosterController.new,
    );

class DriverRosterController extends AsyncNotifier<DriverRoster> {
  @override
  Future<DriverRoster> build() =>
      ref.watch(driversRepositoryProvider).loadDrivers();

  /// Adds a driver, or updates [driver] when given.
  Future<void> save(DriverDraft draft, {Driver? driver}) async {
    await SaveDriver(ref.read(driversRepositoryProvider))(
      draft,
      driver: driver,
    );
    if (!ref.mounted) return;
    // A new driver must not be hidden by an earlier filter.
    if (driver == null) {
      ref.read(driverStatusFilterProvider.notifier).show(null);
    }
    ref.invalidateSelf();
    try {
      await future;
    } catch (_) {
      // The driver was saved; the screen itself shows that loading failed.
    }
  }
}

/// The drivers left by the filter and the search.
final visibleDriversProvider = Provider.autoDispose<List<Driver>>((ref) {
  final drivers =
      ref.watch(driverRosterProvider).value?.drivers ?? const <Driver>[];
  final status = ref.watch(driverStatusFilterProvider);
  final query = ref.watch(searchQueryProvider(AdminDestination.drivers));
  return [
    for (final driver in drivers)
      if ((status == null || driver.status == status) && driver.matches(query))
        driver,
  ];
});
