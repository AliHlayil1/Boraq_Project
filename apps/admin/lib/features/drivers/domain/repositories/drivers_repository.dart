import '../entities/driver.dart';
import '../entities/driver_draft.dart';

/// Refused changes are reported as [DriverChangeNotAllowedException].
abstract interface class DriversRepository {
  Future<DriverRoster> loadDrivers();

  Future<void> addDriver(DriverDraft draft);

  /// A deactivated driver keeps their scheduled trips but gets no new ones.
  Future<void> updateDriver(String driverId, DriverDraft draft);
}
