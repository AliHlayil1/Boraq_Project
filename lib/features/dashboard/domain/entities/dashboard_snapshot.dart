enum ActivityKind { bookingReceived, bookingConfirmed, tripAdded, payment, bus }

enum BookingStatus { confirmed, pending, cancelled }

enum TripStatus { onTime, boarding, scheduled }

enum StatisticsPeriod { last7Days, last30Days, currentMonth }

/// Everything the dashboard shows for one company at one moment.
class DashboardSnapshot {
  const DashboardSnapshot({
    required this.generatedAt,
    required this.isDemo,
    required this.summary,
    required this.tripStatistics,
    required this.activities,
    required this.recentBookings,
    required this.upcomingTrips,
  });

  final DateTime generatedAt;

  /// Whether the values are samples rather than the company's own records.
  final bool isDemo;
  final DashboardSummary summary;
  final Map<StatisticsPeriod, TripStatistics> tripStatistics;
  final List<DashboardActivity> activities;
  final List<RecentBooking> recentBookings;
  final List<UpcomingTrip> upcomingTrips;
}

/// Today's headline figures. Changes are percentages relative to yesterday.
class DashboardSummary {
  const DashboardSummary({
    required this.tripsToday,
    required this.tripsChange,
    required this.activeTrips,
    required this.bookings,
    required this.bookingsChange,
    required this.passengers,
    required this.occupancyPercent,
    required this.revenueSyp,
    required this.revenueChange,
    required this.expensesSyp,
    required this.availableBuses,
    required this.totalBuses,
  });

  final int tripsToday;
  final double tripsChange;
  final int activeTrips;
  final int bookings;
  final double bookingsChange;
  final int passengers;
  final int occupancyPercent;
  final int revenueSyp;
  final double revenueChange;
  final int expensesSyp;
  final int availableBuses;
  final int totalBuses;
}

class TripStatistics {
  const TripStatistics(this.days);

  final List<DailyTripCount> days;

  int get total => days.fold(0, (sum, day) => sum + day.count);

  int get peakCount =>
      days.fold(0, (peak, day) => day.count > peak ? day.count : peak);

  bool isPeak(DailyTripCount day) => day.count > 0 && day.count == peakCount;
}

class DailyTripCount {
  const DailyTripCount({required this.weekday, required this.count});

  /// Uses the [DateTime.weekday] numbering.
  final int weekday;
  final int count;
}

class DashboardActivity {
  const DashboardActivity({
    required this.kind,
    required this.title,
    required this.detail,
    required this.occurredAt,
  });

  final ActivityKind kind;
  final String title;
  final String detail;
  final DateTime occurredAt;
}

class RecentBooking {
  const RecentBooking({
    required this.reference,
    required this.customer,
    required this.origin,
    required this.destination,
    required this.departureAt,
    required this.passengerCount,
    required this.amountSyp,
    required this.status,
  });

  final String reference;
  final String customer;
  final String origin;
  final String destination;
  final DateTime departureAt;
  final int passengerCount;
  final int amountSyp;
  final BookingStatus status;

  /// Whether [query] occurs in the reference, customer or route.
  bool matches(String query) {
    final needle = query.trim().toLowerCase();
    return '$reference $customer $origin – $destination'.toLowerCase().contains(
      needle,
    );
  }
}

class UpcomingTrip {
  const UpcomingTrip({
    required this.origin,
    required this.destination,
    required this.departureAt,
    required this.busPlate,
    required this.driver,
    required this.availableSeats,
    required this.status,
  });

  final String origin;
  final String destination;
  final DateTime departureAt;
  final String busPlate;
  final String driver;
  final int availableSeats;
  final TripStatus status;
}
