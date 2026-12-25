import 'package:flutter/foundation.dart';

import '../domain/entities/bus.dart';
import '../domain/entities/bus_draft.dart';
import '../domain/repositories/buses_repository.dart';
import '../domain/use_cases/save_bus.dart';

enum BusesLoadStatus { loading, ready, failure }

class BusesController extends ChangeNotifier {
  BusesController(this._repository) : _saveBus = SaveBus(_repository);

  final BusesRepository _repository;
  final SaveBus _saveBus;

  var _loadStatus = BusesLoadStatus.loading;
  BusFleet? _fleet;
  BusStatus? _status;
  var _query = '';
  var _isDisposed = false;

  BusesLoadStatus get loadStatus => _loadStatus;
  BusFleet? get fleet => _fleet;

  /// The status shown in the table, or null for all of them.
  BusStatus? get status => _status;

  List<Bus> get visibleBuses => [
    for (final bus in _fleet?.buses ?? const <Bus>[])
      if ((_status == null || bus.status == _status) && bus.matches(_query))
        bus,
  ];

  Future<void> load() {
    _loadStatus = BusesLoadStatus.loading;
    notifyListeners();
    return _refresh();
  }

  /// Adds a bus, or updates [bus] when given.
  Future<void> save(BusDraft draft, {Bus? bus}) async {
    await _saveBus(draft, bus: bus);
    // A new bus must not be hidden by an earlier filter.
    if (bus == null) _status = null;
    await _refresh();
  }

  void filterByStatus(BusStatus? status) {
    _status = status;
    notifyListeners();
  }

  void search(String query) {
    _query = query;
    notifyListeners();
  }

  Future<void> _refresh() async {
    try {
      final fleet = await _repository.loadBuses();
      if (_isDisposed) return;
      _fleet = fleet;
      _loadStatus = BusesLoadStatus.ready;
    } catch (error, stackTrace) {
      if (_isDisposed) return;
      debugPrint('Buses load failed: $error\n$stackTrace');
      _loadStatus = BusesLoadStatus.failure;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
