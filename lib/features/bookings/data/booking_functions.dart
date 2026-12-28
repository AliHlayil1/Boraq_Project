import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/entities/booking_draft.dart';

const _refusals = {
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

/// Calls one of the database's booking functions, which decide what is
/// accepted; their refusals become a [BookingRefusedException].
Future<T> callBookingFunction<T>(
  SupabaseClient client,
  String function,
  PostgrestMap params,
) async {
  try {
    return await client.rpc<T>(function, params: params);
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

/// The passengers as `create_booking` expects them.
List<PostgrestMap> passengerParams(List<PassengerDraft> passengers) => [
  for (final passenger in passengers)
    {
      'full_name': passenger.name.trim(),
      'phone': passenger.phone.trim(),
      'national_id': passenger.nationalId.trim(),
      'seat_number': passenger.seatNumber,
    },
];
