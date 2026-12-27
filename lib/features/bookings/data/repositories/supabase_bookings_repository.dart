import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/data/fetch_all.dart';
import '../../../../core/seating/seat_layout.dart';
import '../../../../core/time/boraq_period.dart';
import '../../../../core/time/syria_time.dart';
import '../../domain/entities/booking.dart';
import '../../domain/entities/booking_draft.dart';
import '../../domain/repositories/bookings_repository.dart';
import '../booking_rows.dart';

/// The signed-in company's bookings. The database's functions decide which
/// changes are accepted; here their refusals are only translated.
class SupabaseBookingsRepository implements BookingsRepository {
  const SupabaseBookingsRepository(this._client, {this._now = SyriaTime.now});

  final SupabaseClient _client;
  final DateTime Function() _now;

  static const _columns =
      'id,number,source,status,total_amount,rejection_reason,'
      'cancellation_requested_at,qr_token,created_at,'
      'trip:trips(${BookingRows.tripColumns}),'
      'passengers(${BookingRows.passengerColumns}),'
      'payments(${BookingRows.paymentColumns})';

  static const _refusals = {
    'not_allowed': BookingRefusal.notAllowed,
    'booking_not_found': BookingRefusal.notAllowed,
    'trip_unavailable': BookingRefusal.tripUnavailable,
    'bookings_stopped': BookingRefusal.bookingsStopped,
    'seat_taken': BookingRefusal.seatTaken,
    'seat_unknown': BookingRefusal.seatTaken,
    'no_seats_left': BookingRefusal.noSeatsLeft,
    'booking_not_pending': BookingRefusal.bookingChanged,
    'booking_not_paid': BookingRefusal.bookingChanged,
    'booking_closed': BookingRefusal.bookingChanged,
    'already_paid': BookingRefusal.bookingChanged,
    'no_cancellation_request': BookingRefusal.bookingChanged,
    'reject_to_refund': BookingRefusal.bookingChanged,
    'already_boarded': BookingRefusal.alreadyBoarded,
  };

  @override
  Future<BookingsOverview> loadBookings(BoraqPeriod period) async {
    final now = _now();
    final range = period.endingOn(now);
    final rows = await fetchAll(
      () => _client
          .from('bookings')
          .select(_columns)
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
      bookings: [for (final row in rows) _booking(row)],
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
    'p_passengers': [
      for (final passenger in draft.passengers)
        {
          'full_name': passenger.name.trim(),
          'phone': passenger.phone.trim(),
          'national_id': passenger.nationalId.trim(),
          'seat_number': passenger.seatNumber,
        },
    ],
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

  Future<void> _call(String function, PostgrestMap params) async {
    try {
      await _client.rpc<void>(function, params: params);
    } on PostgrestException catch (error) {
      final refusal = switch (error.code) {
        // The access rules, and two bookings of a seat at the same instant.
        '42501' => BookingRefusal.notAllowed,
        '23505' => BookingRefusal.seatTaken,
        _ => _refusals[error.message],
      };
      if (refusal == null) rethrow;
      throw BookingRefusedException(refusal);
    }
  }

  static Booking _booking(PostgrestMap row) {
    final cancellationRequestedAt = row['cancellation_requested_at'] as String?;
    return Booking(
      id: row['id'] as String,
      reference: BookingRows.bookingReference(row),
      source: BookingSource.values.byName(row['source'] as String),
      status: BookingStatus.values.byName(row['status'] as String),
      trip: BookingRows.trip(row['trip'] as PostgrestMap),
      passengers: BookingRows.passengers(row['passengers']),
      totalSyp: (row['total_amount'] as num).round(),
      payments: [
        for (final payment in (row['payments'] as List).cast<PostgrestMap>())
          BookingRows.payment(payment),
      ]..sort((a, b) => a.createdAt.compareTo(b.createdAt)),
      rejectionReason: row['rejection_reason'] as String?,
      cancellationRequestedAt: cancellationRequestedAt == null
          ? null
          : SyriaTime.parse(cancellationRequestedAt),
      ticketToken: row['qr_token'] as String,
      createdAt: SyriaTime.parse(row['created_at'] as String),
    );
  }
}
