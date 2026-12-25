import 'package:flutter/foundation.dart';

import '../domain/entities/trip.dart';
import '../domain/entities/trip_draft.dart';
import '../domain/entities/trips_overview.dart';
import '../domain/repositories/trips_repository.dart';
import '../domain/use_cases/add_trip_expense.dart';
import '../domain/use_cases/cancel_trip.dart';
import '../domain/use_cases/load_trips.dart';
import '../domain/use_cases/schedule_trip.dart';
import '../domain/use_cases/update_trip.dart';

enum TripsLoadStatus { loading, ready, failure }

/// Holds the trips screen's view state: load status, shown day and filters.
class TripsController extends ChangeNotifier {
  TripsController(TripsRepository repository)
    : _loadTrips = LoadTrips(repository),
      _scheduleTrip = ScheduleTrip(repository),
      _updateTrip = UpdateTrip(repository),
      _cancelTrip = CancelTrip(repository),
      _addExpense = AddTripExpense(repository);

  final LoadTrips _loadTrips;
  final ScheduleTrip _scheduleTrip;
  final UpdateTrip _updateTrip;
  final CancelTrip _cancelTrip;
  final AddTripExpense _addExpense;

  var _status = TripsLoadStatus.loading;
  TripsOverview? _overview;
  DateTime? _day;
  TripStatus? _tripStatus;
  String? _city;
  var _query = '';
  var _isDisposed = false;

  /// Only the latest load may change the screen; earlier ones can finish late.
  var _lastLoad = 0;

  TripsLoadStatus get status => _status;
  TripsOverview? get overview => _overview;

  /// The day the table lists; today until another one is chosen.
  DateTime get day => _day ?? _overview?.generatedAt ?? DateTime.now();

  /// The status shown in the table, or null for all of them.
  TripStatus? get tripStatus => _tripStatus;

  /// The city trips must start or end in, or null for any.
  String? get city => _city;

  List<Trip> get visibleTrips {
    final overview = _overview;
    if (overview == null) return const [];
    return [
      for (final trip in overview.trips)
        if (trip.departsOn(day) &&
            (_tripStatus == null || trip.status == _tripStatus) &&
            (_city == null || trip.serves(_city!)) &&
            trip.matches(_query))
          trip,
    ];
  }

  Future<void> load() {
    _status = TripsLoadStatus.loading;
    notifyListeners();
    return _refresh();
  }

  /// Adds the trip and shows its day without filters that could hide it.
  Future<void> schedule(TripDraft draft) async {
    await _scheduleTrip(draft);
    _day = draft.departureAt;
    _tripStatus = null;
    _city = null;
    await _refresh();
  }

  Future<void> update(Trip trip, TripDraft draft) async {
    await _updateTrip(trip, draft);
    await _refresh();
  }

  Future<void> cancel(Trip trip) async {
    await _cancelTrip(trip);
    await _refresh();
  }

  Future<void> addExpense(Trip trip, TripExpense expense) async {
    await _addExpense(trip, expense);
    await _refresh();
  }

  Future<void> showDay(DateTime day) {
    _day = day;
    return load();
  }

  void filterByStatus(TripStatus? status) {
    _tripStatus = status;
    notifyListeners();
  }

  void filterByCity(String? city) {
    _city = city;
    notifyListeners();
  }

  void search(String query) {
    _query = query;
    notifyListeners();
  }

  Future<void> _refresh() async {
    final load = ++_lastLoad;
    try {
      final overview = await _loadTrips(day: _day);
      if (_isDisposed || load != _lastLoad) return;
      _overview = overview;
      _status = TripsLoadStatus.ready;
    } catch (error, stackTrace) {
      if (_isDisposed || load != _lastLoad) return;
      debugPrint('Trips load failed: $error\n$stackTrace');
      _status = TripsLoadStatus.failure;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
