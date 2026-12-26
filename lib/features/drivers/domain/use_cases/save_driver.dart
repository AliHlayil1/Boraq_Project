import '../entities/driver.dart';
import '../entities/driver_draft.dart';
import '../repositories/drivers_repository.dart';

/// Adds a driver, or updates [Driver] when one is given.
class SaveDriver {
  const SaveDriver(this._repository);

  final DriversRepository _repository;

  Future<void> call(DriverDraft draft, {Driver? driver}) async {
    if (!draft.isValid) {
      throw ArgumentError('A driver needs a name and a phone number');
    }
    return driver == null
        ? _repository.addDriver(draft)
        : _repository.updateDriver(driver.id, draft);
  }
}
