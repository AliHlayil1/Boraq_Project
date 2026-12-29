import '../entities/bus.dart';
import '../entities/bus_draft.dart';

/// Refused changes are reported as [BusRefusedException].
abstract interface class BusesRepository {
  Future<BusFleet> loadBuses();

  Future<void> addBus(BusDraft draft);

  /// A new layout reaches only the upcoming trips without sold seats.
  Future<void> updateBus(String busId, BusDraft draft);
}
