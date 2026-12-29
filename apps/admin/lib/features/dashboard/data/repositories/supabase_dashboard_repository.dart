import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:boraq_shared/core/data/fetch_all.dart';
import 'package:boraq_shared/core/time/syria_time.dart';
import 'package:boraq_shared/features/bookings/data/booking_rows.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart'
    show BookingStatus;
import 'package:boraq_shared/features/trips/domain/entities/trip.dart'
    show TripStatus;

import '../../domain/entities/dashboard_snapshot.dart';
import '../../domain/repositories/dashboard_repository.dart';

/// The signed-in company's figures, as the database's access rules allow.
class SupabaseDashboardRepository implements DashboardRepository {
  const SupabaseDashboardRepository(this._client, {this._now = SyriaTime.now});

  static const _recentBookings = 10;
  static const _upcomingTrips = 4;
  static const _seatColumns =
      'seats:seat_layout->seats,bookings(passengers_count,status)';

  final SupabaseClient _client;
  final DateTime Function() _now;

  @override
  Future<DashboardSnapshot> loadDashboard() async {
    final now = _now();
    DateTime day(int offset) => DateTime(now.year, now.month, now.day + offset);
    final (today, yesterday, tomorrow) = (day(0), day(-1), day(1));
    bool isToday(DateTime time) =>
        !time.isBefore(today) && time.isBefore(tomorrow);
    bool isYesterday(DateTime time) =>
        !time.isBefore(yesterday) && time.isBefore(today);
    String at(DateTime time) => SyriaTime.toTimestamp(time);
    // Covers every period of the chart: a month has up to 31 days.
    final chartStart = day(-30);

    final (
      trips,
      todayTrips,
      bookings,
      payments,
      expenses,
      buses,
      recent,
      upcoming,
    ) = await (
      fetchAll(
        () => _client
            .from('trips')
            .select('departure_time,status')
            .gte('departure_time', at(chartStart))
            .lt('departure_time', at(tomorrow))
            .order('departure_time', ascending: true)
            .order('id', ascending: true),
      ),
      _client
          .from('trips')
          .select(_seatColumns)
          .neq('status', 'cancelled')
          .gte('departure_time', at(today))
          .lt('departure_time', at(tomorrow)),
      fetchAll(
        () => _client
            .from('bookings')
            .select('created_at')
            .gte('created_at', at(yesterday))
            .lt('created_at', at(tomorrow))
            .order('number', ascending: true),
      ),
      // The last change of a paid payment is when it was paid.
      fetchAll(
        () => _client
            .from('payments')
            .select('amount,updated_at')
            .eq('status', 'paid')
            .gte('updated_at', at(yesterday))
            .lt('updated_at', at(tomorrow))
            .order('id', ascending: true),
      ),
      fetchAll(
        () => _client
            .from('expenses')
            .select('amount')
            .eq('recorded_on', today.toIso8601String().substring(0, 10))
            .order('id', ascending: true),
      ),
      _client
          .from('buses')
          .select('is_active,trips(id)')
          // Narrows the embedded trips, not the buses.
          .eq('trips.status', 'ongoing'),
      _client
          .from('bookings')
          .select(
            'number,status,passengers_count,total_amount,'
            'trip:trips(${BookingRows.tripColumns}),'
            'passengers(${BookingRows.passengerColumns})',
          )
          .order('number', ascending: false)
          .limit(_recentBookings),
      _client
          .from('trips')
          .select(
            '${BookingRows.tripColumns},$_seatColumns,'
            'bus:buses(plate_number),driver:drivers(full_name)',
          )
          .eq('status', 'scheduled')
          .gt('departure_time', at(now))
          .order('departure_time', ascending: true)
          .limit(_upcomingTrips),
    ).wait;

    final departures = [
      for (final row in trips)
        (
          at: SyriaTime.parse(row['departure_time'] as String),
          status: TripStatus.values.byName(row['status'] as String),
        ),
    ];
    int departing(bool Function(DateTime time) on) => departures
        .where((trip) => trip.status != TripStatus.cancelled && on(trip.at))
        .length;
    final bookedAt = [
      for (final row in bookings) SyriaTime.parse(row['created_at'] as String),
    ];
    int paid(bool Function(DateTime time) on) => _sum(
      payments.where((row) => on(SyriaTime.parse(row['updated_at'] as String))),
    );

    return DashboardSnapshot(
      generatedAt: now,
      isDemo: false,
      summary: DashboardSummary(
        tripsToday: departing(isToday),
        tripsYesterday: departing(isYesterday),
        activeTrips: departures
            .where((trip) => trip.status == TripStatus.ongoing)
            .length,
        bookingsToday: bookedAt.where(isToday).length,
        bookingsYesterday: bookedAt.where(isYesterday).length,
        passengersToday: todayTrips.fold(0, (sum, row) => sum + _taken(row)),
        seatsToday: todayTrips.fold(0, (sum, row) => sum + _seats(row)),
        revenueTodaySyp: paid(isToday),
        revenueYesterdaySyp: paid(isYesterday),
        expensesTodaySyp: _sum(expenses),
        availableBuses: buses
            .where(
              (row) =>
                  row['is_active'] as bool && (row['trips'] as List).isEmpty,
            )
            .length,
        totalBuses: buses.length,
      ),
      tripStatistics: {
        for (final period in StatisticsPeriod.values)
          period: TripStatistics.of(
            [
              for (final trip in departures)
                if (trip.status == TripStatus.ongoing ||
                    trip.status == TripStatus.completed)
                  trip.at,
            ],
            period: period,
            now: now,
          ),
      },
      recentBookings: [
        for (final row in recent)
          RecentBooking(
            reference: BookingRows.bookingReference(row),
            customer: BookingRows.passengers(row['passengers']).first.name,
            trip: BookingRows.trip(row['trip'] as PostgrestMap),
            passengerCount: row['passengers_count'] as int,
            amountSyp: (row['total_amount'] as num).round(),
            status: BookingStatus.values.byName(row['status'] as String),
          ),
      ],
      upcomingTrips: [
        for (final row in upcoming)
          UpcomingTrip(
            trip: BookingRows.trip(row),
            busPlate: (row['bus'] as PostgrestMap)['plate_number'] as String,
            driver: (row['driver'] as PostgrestMap)['full_name'] as String,
            availableSeats: _seats(row) - _taken(row),
          ),
      ],
    );
  }

  static int _sum(Iterable<PostgrestMap> rows) =>
      rows.fold(0, (sum, row) => sum + (row['amount'] as num).round());

  static int _seats(PostgrestMap trip) => (trip['seats'] as List).length;

  static int _taken(PostgrestMap trip) =>
      BookingRows.takenSeats(trip['bookings']);
}
