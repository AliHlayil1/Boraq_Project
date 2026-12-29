import 'package:boraq_shared/core/formatting/percent.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';

enum StatisticsPeriod { last7Days, last30Days, currentMonth }

/// Everything the dashboard shows for one company at one moment.
class DashboardSnapshot {
  const DashboardSnapshot({
    required this.generatedAt,
    required this.isDemo,
    required this.summary,
    required this.tripStatistics,
    required this.recentBookings,
    required this.upcomingTrips,
  });

  final DateTime generatedAt;

  /// Whether the values are samples rather than the company's own records.
  final bool isDemo;
  final DashboardSummary summary;
  final Map<StatisticsPeriod, TripStatistics> tripStatistics;
  final List<RecentBooking> recentBookings;
  final List<UpcomingTrip> upcomingTrips;
}

/// Today's headline figures, with yesterday's to compare them to.
class DashboardSummary {
  const DashboardSummary({
    required this.tripsToday,
    required this.tripsYesterday,
    required this.activeTrips,
    required this.bookingsToday,
    required this.bookingsYesterday,
    required this.passengersToday,
    required this.seatsToday,
    required this.revenueTodaySyp,
    required this.revenueYesterdaySyp,
    required this.expensesTodaySyp,
    required this.availableBuses,
    required this.totalBuses,
  });

  /// Trips departing on the day, without cancelled ones.
  final int tripsToday;
  final int tripsYesterday;

  /// Trips under way now.
  final int activeTrips;

  /// Bookings made on the day.
  final int bookingsToday;
  final int bookingsYesterday;

  /// Passengers holding a seat on today's trips.
  final int passengersToday;

  /// All seats on today's trips.
  final int seatsToday;

  /// Paid on the day and not refunded.
  final int revenueTodaySyp;
  final int revenueYesterdaySyp;

  /// Recorded today.
  final int expensesTodaySyp;

  /// Active buses that are not on a trip.
  final int availableBuses;
  final int totalBuses;

  int get occupancyPercent => percentOf(passengersToday, seatsToday);
}

/// Trips under way or completed, counted by the weekday they departed on.
class TripStatistics {
  const TripStatistics(this.days);

  factory TripStatistics.of(
    Iterable<DateTime> departures, {
    required StatisticsPeriod period,
    required DateTime now,
  }) {
    final from = switch (period) {
      StatisticsPeriod.last7Days => DateTime(now.year, now.month, now.day - 6),
      StatisticsPeriod.last30Days => DateTime(
        now.year,
        now.month,
        now.day - 29,
      ),
      StatisticsPeriod.currentMonth => DateTime(now.year, now.month),
    };
    final to = DateTime(now.year, now.month, now.day + 1);
    final counts = List.filled(7, 0);
    for (final time in departures) {
      if (!time.isBefore(from) && time.isBefore(to)) counts[time.weekday - 1]++;
    }
    // Seven consecutive days end today; other periods show a Syrian week.
    final first = period == StatisticsPeriod.last7Days
        ? from.weekday
        : DateTime.saturday;
    return TripStatistics([
      for (var index = first - 1; index < first + 6; index++)
        DailyTripCount(weekday: index % 7 + 1, count: counts[index % 7]),
    ]);
  }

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

class RecentBooking {
  const RecentBooking({
    required this.reference,
    required this.customer,
    required this.trip,
    required this.passengerCount,
    required this.amountSyp,
    required this.status,
  });

  final String reference;

  /// The first passenger, who stands for the booking.
  final String customer;
  final BookingTrip trip;
  final int passengerCount;
  final int amountSyp;
  final BookingStatus status;

  /// Whether [query] occurs in the reference, customer or route.
  bool matches(String query) => '$reference $customer ${trip.route}'
      .toLowerCase()
      .contains(query.trim().toLowerCase());
}

class UpcomingTrip {
  const UpcomingTrip({
    required this.trip,
    required this.busPlate,
    required this.driver,
    required this.availableSeats,
  });

  final BookingTrip trip;
  final String busPlate;
  final String driver;
  final int availableSeats;
}
