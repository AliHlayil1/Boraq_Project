import 'package:flutter/foundation.dart';

import '../domain/entities/dashboard_snapshot.dart';
import '../domain/use_cases/load_dashboard.dart';

enum DashboardStatus { loading, ready, failure }

/// Holds the dashboard's view state: load status, chart period and the
/// bookings filter.
class DashboardController extends ChangeNotifier {
  DashboardController(this._loadDashboard);

  final LoadDashboard _loadDashboard;

  var _status = DashboardStatus.loading;
  var _period = StatisticsPeriod.last7Days;
  DashboardSnapshot? _snapshot;
  BookingStatus? _bookingStatus;
  var _query = '';
  var _isDisposed = false;

  DashboardStatus get status => _status;
  DashboardSnapshot? get snapshot => _snapshot;
  StatisticsPeriod get period => _period;

  /// The booking status shown in the table, or null for all of them.
  BookingStatus? get bookingStatus => _bookingStatus;

  TripStatistics get tripStatistics =>
      _snapshot?.tripStatistics[_period] ?? const TripStatistics([]);

  List<RecentBooking> get visibleBookings => [
    for (final booking in _snapshot?.recentBookings ?? const <RecentBooking>[])
      if ((_bookingStatus == null || booking.status == _bookingStatus) &&
          booking.matches(_query))
        booking,
  ];

  Future<void> load() async {
    _status = DashboardStatus.loading;
    notifyListeners();
    try {
      final snapshot = await _loadDashboard();
      if (_isDisposed) return;
      _snapshot = snapshot;
      _status = DashboardStatus.ready;
    } catch (error, stackTrace) {
      if (_isDisposed) return;
      debugPrint('Dashboard load failed: $error\n$stackTrace');
      _status = DashboardStatus.failure;
    }
    notifyListeners();
  }

  void selectPeriod(StatisticsPeriod period) {
    _period = period;
    notifyListeners();
  }

  void filterByStatus(BookingStatus? status) {
    _bookingStatus = status;
    notifyListeners();
  }

  void search(String query) {
    _query = query;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
