import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:boraq_shared/core/data/fetch_all.dart';
import 'package:boraq_shared/core/seating/seat_layout.dart';
import 'package:boraq_shared/core/time/boraq_period.dart';
import 'package:boraq_shared/core/time/syria_time.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking_draft.dart';

import '../../domain/repositories/bookings_repository.dart';

import 'package:boraq_shared/features/bookings/data/booking_functions.dart';
import 'package:boraq_shared/features/bookings/data/booking_rows.dart';

/// The signed-in company's bookings. The database's functions decide which
/// changes are accepted; here their refusals are only translated.
class SupabaseBookingsRepository implements BookingsRepository {
  const SupabaseBookingsRepository(this._client, {this._now = SyriaTime.now});

  final SupabaseClient _client;
  final DateTime Function() _now;

  @override
  Future<BookingsOverview> loadBookings(BoraqPeriod period) async {
    final now = _now();
    final range = period.endingOn(now);
    final rows = await fetchAll(
      () => _client
          .from('bookings')
          .select(
            '${BookingRows.bookingColumns},trip:trips(${BookingRows.tripColumns})',
          )
          .or(
            'and(created_at.gte.${SyriaTime.toTimestamp(range.from)},'
            'created_at.lt.${SyriaTime.toTimestamp(range.to)}),'
            'status.eq.pending,'
            'and(status.eq.confirmed,cancellation_requested_at.not.is.null)',
          )
          .order('number', ascending: false),
    );
    return BookingsOverview(
      generatedAt: now,
      isDemo: false,
      bookings: [
        for (final row in rows)
          BookingRows.booking(row, row['trip'] as PostgrestMap),
      ],
    );
  }

  @override
  Future<List<BookableTrip>> loadBookableTrips() async {
    final rows = await fetchAll(
      () => _client
          .from('trips')
          .select('${BookingRows.tripColumns},price_syp')
          .eq('status', 'scheduled')
          .gt('departure_time', SyriaTime.toTimestamp(_now()))
          .order('departure_time', ascending: true)
          .order('id', ascending: true),
    );
    return [
      for (final row in rows)
        BookableTrip(
          trip: BookingRows.trip(row),
          priceSyp: (row['price_syp'] as num).round(),
        ),
    ];
  }

  @override
  Future<TripSeats> loadSeats(String tripId) async {
    final (trip, passengers) = await (
      _client.from('trips').select('seat_layout').eq('id', tripId).single(),
      _client
          .from('passengers')
          .select('seat_number')
          .eq('trip_id', tripId)
          .not('seat_number', 'is', null),
    ).wait;
    return TripSeats(
      layout: SeatLayout.fromJson(trip['seat_layout'] as PostgrestMap),
      taken: {for (final row in passengers) row['seat_number'] as String},
    );
  }

  @override
  Future<void> createBooking(BookingDraft draft) => _call('create_booking', {
    'p_trip_id': draft.trip.trip.id,
    'p_payment_method': draft.method.name,
    'p_passengers': passengerParams(draft.passengers),
  });

  @override
  Future<void> confirmBooking(String bookingId) =>
      _call('confirm_booking', {'p_booking_id': bookingId});

  @override
  Future<void> rejectBooking(String bookingId, String reason) =>
      _call('reject_booking', {'p_booking_id': bookingId, 'p_reason': reason});

  @override
  Future<void> resolveCancellation(String bookingId, {required bool approve}) =>
      _call('resolve_booking_cancellation', {
        'p_booking_id': bookingId,
        'p_approve': approve,
      });

  @override
  Future<void> payBooking(String bookingId, {required bool succeeds}) =>
      _call('pay_booking', {'p_booking_id': bookingId, 'p_succeeds': succeeds});

  @override
  Future<void> changeSeat(String passengerId, String seatNumber) => _call(
    'change_seat',
    {'p_passenger_id': passengerId, 'p_seat_number': seatNumber},
  );

  Future<void> _call(String function, PostgrestMap params) =>
      callBookingFunction<void>(_client, function, params);
}
