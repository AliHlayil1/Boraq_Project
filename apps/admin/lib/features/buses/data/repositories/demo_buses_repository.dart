import 'package:boraq_shared/core/seating/seat_layout.dart';

import '../../domain/entities/bus.dart';
import '../../domain/entities/bus_draft.dart';
import '../../domain/repositories/buses_repository.dart';

/// Keeps sample buses in memory for the demo app.
class DemoBusesRepository implements BusesRepository {
  late final List<Bus> _buses = [
    _sample('204-د', 'بولمان VIP', SeatTemplate.vip, rows: 12),
    _sample('118-ح', 'بولمان مكيف', SeatTemplate.twoTwo, isOnTrip: true),
    _sample('402-د', 'مرسيدس ترافيغو', SeatTemplate.twoTwo),
    _sample('308-ح', 'هيونداي كاونتي', SeatTemplate.twoOne, rows: 10),
    _sample('512-ح', 'سكانيا تورينغ', SeatTemplate.twoTwo, isActive: false),
  ];

  static Bus _sample(
    String plate,
    String name,
    SeatTemplate template, {
    int rows = 11,
    bool isActive = true,
    bool isOnTrip = false,
  }) => Bus(
    id: plate,
    name: name,
    plate: plate,
    layout: SeatLayout.fromTemplate(template, rows: rows),
    isActive: isActive,
    isOnTrip: isOnTrip,
  );

  @override
  Future<BusFleet> loadBuses() async =>
      BusFleet(isDemo: true, buses: List.unmodifiable(_buses));

  @override
  Future<void> addBus(BusDraft draft) async {
    _refuseTakenPlate(draft.plate);
    _buses.add(_build('bus-${_buses.length}', draft, isOnTrip: false));
  }

  @override
  Future<void> updateBus(String busId, BusDraft draft) async {
    _refuseTakenPlate(draft.plate, except: busId);
    final index = _buses.indexWhere((bus) => bus.id == busId);
    _buses[index] = _build(busId, draft, isOnTrip: _buses[index].isOnTrip);
  }

  void _refuseTakenPlate(String plate, {String? except}) {
    if (_buses.any((bus) => bus.plate == plate.trim() && bus.id != except)) {
      throw const BusRefusedException(BusRefusal.plateTaken);
    }
  }

  static Bus _build(String id, BusDraft draft, {required bool isOnTrip}) => Bus(
    id: id,
    name: draft.name.trim(),
    plate: draft.plate.trim(),
    layout: draft.layout,
    isActive: draft.isActive,
    isOnTrip: isOnTrip,
  );
}
