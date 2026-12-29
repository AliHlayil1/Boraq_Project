import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:boraq_shared/core/data/fetch_all.dart';
import 'package:boraq_shared/core/seating/seat_layout.dart';
import 'package:boraq_shared/core/time/syria_time.dart';
import 'package:boraq_shared/features/bookings/data/booking_functions.dart';
import 'package:boraq_shared/features/bookings/data/booking_rows.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking_draft.dart';
import 'package:boraq_shared/features/trips/domain/entities/trip.dart';

import '../domain/customer_repository.dart';
import '../domain/customer_trip.dart';

/// Public trips come from the view `public_trips`, and those of the signed-in
/// customer from `booked_trips`, because customers read no buses.
class SupabaseCustomerRepository implements CustomerRepository {
  const SupabaseCustomerRepository(this._client);

  final SupabaseClient _client;

  static const _tripColumns =
      'id,number,company_id,company_name,bus_name,bus_plate,origin_city,'
      'destination_city,departure_time,arrival_time,price_syp,seat_layout,'
      'reserved_seats';

  @override
  Future<List<TravelCompany>> loadCompanies() async {
    final rows = await fetchAll(
      () => _client
          .from('companies')
          .select('id,name,city')
          .eq('is_active', true)
          .eq('accepts_bookings', true)
          .order('name', ascending: true)
          .order('id', ascending: true),
    );
    return [
      for (final row in rows)
        TravelCompany(
          id: row['id'] as String,
          name: row['name'] as String,
          city: row['city'] as String?,
        ),
    ];
  }

  @override
  Future<List<CustomerTrip>> searchTrips(TripSearch search) async {
    final rows = await fetchAll(() {
      var query = _client.from('public_trips').select(_tripColumns);
      if (search.origin case final origin?) {
        query = query.eq('origin_city', origin);
      }
      if (search.destination case final destination?) {
        query = query.eq('destination_city', destination);
      }
      if (search.companyId case final companyId?) {
        query = query.eq('company_id', companyId);
      }
      if (search.day case final day?) {
        final next = DateTime(day.year, day.month, day.day + 1);
        query = query
            .gte(
              'departure_time',
              SyriaTime.toTimestamp(DateTime(day.year, day.month, day.day)),
            )
            .lt('departure_time', SyriaTime.toTimestamp(next));
      }
      return query
          .order('departure_time', ascending: true)
          .order('id', ascending: true);
    });
    return [for (final row in rows) _trip(row)];
  }

  @override
  Future<TripDetails?> loadTrip(String tripId) async {
    final (row, stops) = await (
      _client
          .from('public_trips')
          .select(_tripColumns)
          .eq('id', tripId)
          .maybeSingle(),
      loadRestStops(tripId),
    ).wait;
    return row == null ? null : TripDetails(trip: _trip(row), restStops: stops);
  }

  @override
  Future<List<CustomerBooking>> loadBookings() async {
    final (bookings, trips) = await (
      fetchAll(
        () => _client
            .from('bookings')
            .select('trip_id,${BookingRows.bookingColumns}')
            .order('number', ascending: false),
      ),
      fetchAll(
        () => _client
            .from('booked_trips')
            .select('$_tripColumns,status,company_phone')
            .order('id', ascending: true),
      ),
    ).wait;
    final tripOf = {for (final row in trips) row['id'] as String: row};
    return [
      for (final row in bookings)
        // A trip booked between the two answers waits for the next load.
        if (tripOf[row['trip_id']] case final trip?)
          CustomerBooking(
            booking: BookingRows.booking(row, trip),
            trip: _trip(trip),
          ),
    ];
  }

  @override
  Future<String> createBooking(
    String tripId,
    List<PassengerDraft> passengers,
  ) => callBookingFunction<String>(_client, 'create_booking', {
    'p_trip_id': tripId,
    'p_payment_method': 'electronic',
    'p_passengers': passengerParams(passengers),
  });

  @override
  Future<void> payBooking(String bookingId, {required bool succeeds}) =>
      callBookingFunction<void>(_client, 'pay_booking', {
        'p_booking_id': bookingId,
        'p_succeeds': succeeds,
      });

  @override
  Future<void> changeSeat(String passengerId, String seatNumber) =>
      callBookingFunction<void>(_client, 'change_seat', {
        'p_passenger_id': passengerId,
        'p_seat_number': seatNumber,
      });

  @override
  Future<void> requestCancellation(String bookingId) =>
      callBookingFunction<void>(_client, 'request_booking_cancellation', {
        'p_booking_id': bookingId,
      });

  @override
  Future<List<RestStop>> loadRestStops(String tripId) async {
    final rows = await _client
        .from('trip_rest_stops')
        .select('name,duration_minutes')
        .eq('trip_id', tripId)
        .order('position', ascending: true);
    return [
      for (final row in rows)
        RestStop(
          name: row['name'] as String,
          duration: Duration(minutes: row['duration_minutes'] as int),
        ),
    ];
  }

  static CustomerTrip _trip(PostgrestMap row) => CustomerTrip(
    // The view of trips on offer has no status: all of them are scheduled.
    trip: BookingRows.trip({'status': TripStatus.scheduled.name, ...row}),
    companyId: row['company_id'] as String,
    companyName: row['company_name'] as String,
    companyPhone: row['company_phone'] as String?,
    busName: row['bus_name'] as String,
    busPlate: row['bus_plate'] as String,
    arrivalAt: SyriaTime.parse(row['arrival_time'] as String),
    priceSyp: (row['price_syp'] as num).round(),
    seats: TripSeats(
      layout: SeatLayout.fromJson(row['seat_layout'] as PostgrestMap),
      taken: {...(row['reserved_seats'] as List).cast<String>()},
    ),
  );
}
