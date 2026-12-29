import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_shared/features/trips/domain/entities/trip.dart'
    show TripStatus;

import '../../domain/entities/dashboard_snapshot.dart';
import '../../domain/repositories/dashboard_repository.dart';

/// Sample figures for the demo app.
class DemoDashboardRepository implements DashboardRepository {
  DemoDashboardRepository({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  @override
  Future<DashboardSnapshot> loadDashboard() async {
    final now = _clock();
    DateTime at(int hour, [int minute = 0]) =>
        DateTime(now.year, now.month, now.day, hour, minute);
    BookingTrip trip(
      int number,
      String origin,
      String destination,
      DateTime departureAt,
    ) => BookingTrip(
      id: 'trip-$number',
      reference: '#TRP-$number',
      origin: origin,
      destination: destination,
      departureAt: departureAt,
      status: TripStatus.scheduled,
    );

    return DashboardSnapshot(
      generatedAt: now,
      isDemo: true,
      summary: const DashboardSummary(
        tripsToday: 42,
        tripsYesterday: 39,
        activeTrips: 14,
        bookingsToday: 318,
        bookingsYesterday: 279,
        passengersToday: 1245,
        seatsToday: 1448,
        revenueTodaySyp: 18450000,
        revenueYesterdaySyp: 16850000,
        expensesTodaySyp: 4820000,
        availableBuses: 19,
        totalBuses: 34,
      ),
      tripStatistics: {
        StatisticsPeriod.last7Days: _statistics(
          [34, 38, 36, 40, 35, 45, 42],
          // Seven consecutive days ending today.
          firstWeekday: now.weekday % 7 + 1,
        ),
        StatisticsPeriod.last30Days: _statistics([
          148,
          162,
          155,
          160,
          152,
          185,
          158,
        ]),
        StatisticsPeriod.currentMonth: _statistics([
          124,
          136,
          128,
          132,
          129,
          154,
          137,
        ]),
      },
      recentBookings: [
        RecentBooking(
          reference: '#BRQ-9421',
          customer: 'طارق العلي',
          trip: trip(401, 'دمشق', 'حلب', at(14, 30)),
          passengerCount: 3,
          amountSyp: 450000,
          status: BookingStatus.confirmed,
        ),
        RecentBooking(
          reference: '#BRQ-9420',
          customer: 'ريم السالم',
          trip: trip(402, 'حمص', 'اللاذقية', at(15, 15)),
          passengerCount: 1,
          amountSyp: 150000,
          status: BookingStatus.pending,
        ),
        RecentBooking(
          reference: '#BRQ-9419',
          customer: 'وسيم حمزة',
          trip: trip(403, 'دمشق', 'طرطوس', at(16)),
          passengerCount: 2,
          amountSyp: 250000,
          status: BookingStatus.confirmed,
        ),
        RecentBooking(
          reference: '#BRQ-9417',
          customer: 'لينا الخوري',
          trip: trip(404, 'حلب', 'حماة', at(17)),
          passengerCount: 2,
          amountSyp: 180000,
          status: BookingStatus.cancelled,
        ),
        RecentBooking(
          reference: '#BRQ-9416',
          customer: 'فادي بركات',
          trip: trip(405, 'دمشق', 'إدلب', at(17, 45)),
          passengerCount: 4,
          amountSyp: 480000,
          status: BookingStatus.confirmed,
        ),
      ],
      upcomingTrips: [
        UpcomingTrip(
          trip: trip(406, 'دمشق', 'حلب', at(14, 30)),
          busPlate: '204-د',
          driver: 'خالد المحمد',
          availableSeats: 6,
        ),
        UpcomingTrip(
          trip: trip(407, 'حمص', 'اللاذقية', at(15, 15)),
          busPlate: '118-ح',
          driver: 'ماهر الصباغ',
          availableSeats: 14,
        ),
        UpcomingTrip(
          trip: trip(408, 'دمشق', 'طرطوس', at(16)),
          busPlate: '402-د',
          driver: 'باسل ديب',
          availableSeats: 11,
        ),
        UpcomingTrip(
          trip: trip(409, 'حماة', 'إدلب', at(17, 45)),
          busPlate: '308-ح',
          driver: 'عماد الدين حسن',
          availableSeats: 18,
        ),
      ],
    );
  }

  static TripStatistics _statistics(
    List<int> counts, {
    int firstWeekday = DateTime.saturday,
  }) {
    return TripStatistics([
      for (final (index, count) in counts.indexed)
        DailyTripCount(
          weekday: (firstWeekday - 1 + index) % 7 + 1,
          count: count,
        ),
    ]);
  }
}
