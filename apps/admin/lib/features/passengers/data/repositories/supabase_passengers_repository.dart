import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:boraq_shared/core/time/boraq_period.dart';
import 'package:boraq_shared/core/time/syria_time.dart';
import 'package:boraq_shared/features/bookings/data/booking_rows.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';

import '../../domain/entities/trip_passenger.dart';
import '../../domain/repositories/passengers_repository.dart';

/// The signed-in company's passengers, as the database's access rules allow.
class SupabasePassengersRepository implements PassengersRepository {
  const SupabasePassengersRepository(this._client, {this._now = SyriaTime.now});

  final SupabaseClient _client;
  final DateTime Function() _now;

  @override
  Future<PassengersOverview> loadPassengers({DateTime? day}) async {
    final now = _now();
    final range = BoraqPeriod.today.endingOn(day ?? now);
    final rows = await _client
        .from('trips')
        .select(
          '${BookingRows.tripColumns},'
          'bookings(number,status,'
          'passengers(${BookingRows.passengerColumns}))',
        )
        // Narrows the embedded bookings, not the trips.
        .inFilter('bookings.status', ['pending', 'confirmed'])
        .gte('departure_time', SyriaTime.toTimestamp(range.from))
        .lt('departure_time', SyriaTime.toTimestamp(range.to))
        .order('departure_time', ascending: true);
    return PassengersOverview(
      generatedAt: now,
      isDemo: false,
      trips: [for (final row in rows) BookingRows.trip(row)],
      passengers: [for (final row in rows) ..._passengers(row)],
    );
  }

  static List<TripPassenger> _passengers(PostgrestMap row) {
    final trip = BookingRows.trip(row);
    return [
      for (final booking in (row['bookings'] as List).cast<PostgrestMap>())
        for (final passenger in BookingRows.passengers(booking['passengers']))
          TripPassenger(
            passenger: passenger,
            trip: trip,
            bookingReference: BookingRows.bookingReference(booking),
            bookingStatus: BookingStatus.values.byName(
              booking['status'] as String,
            ),
          ),
    ]..sort(
      (a, b) => compareSeats(a.passenger.seatNumber, b.passenger.seatNumber),
    );
  }
}
