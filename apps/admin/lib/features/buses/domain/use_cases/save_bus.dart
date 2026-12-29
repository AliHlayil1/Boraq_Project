import '../entities/bus.dart';
import '../entities/bus_draft.dart';
import '../repositories/buses_repository.dart';

/// Adds a bus, or updates [Bus] when one is given.
class SaveBus {
  const SaveBus(this._repository);

  final BusesRepository _repository;

  Future<void> call(BusDraft draft, {Bus? bus}) async {
    if (!draft.isValid) {
      throw ArgumentError('A bus needs a name, a plate and at least one seat');
    }
    return bus == null
        ? _repository.addBus(draft)
        : _repository.updateBus(bus.id, draft);
  }
}
