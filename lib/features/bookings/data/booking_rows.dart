import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestMap;

import '../../../core/time/syria_time.dart';
import '../../trips/domain/entities/trip.dart' show TripStatus;
import '../domain/entities/booking.dart';

/// Reads the rows that several repositories share.
abstract final class BookingRows {
  static const tripColumns =
      'id,number,origin_city,destination_city,departure_time,status';
  static const paymentColumns = 'id,method,amount,status,created_at,updated_at';
  static const passengerColumns =
      'id,full_name,phone,national_id,seat_number,is_boarded';

  static const bookingColumns =
      'id,number,source,status,total_amount,rejection_reason,'
      'cancellation_requested_at,qr_token,created_at,'
      'passengers($passengerColumns),payments($paymentColumns)';

  static String bookingReference(PostgrestMap row) => '#BRQ-${row['number']}';

  static BookingTrip trip(PostgrestMap row) => BookingTrip(
    id: row['id'] as String,
    reference: '#TRP-${row['number']}',
    origin: row['origin_city'] as String,
    destination: row['destination_city'] as String,
    departureAt: SyriaTime.parse(row['departure_time'] as String),
    status: TripStatus.values.byName(row['status'] as String),
  );

  static Payment payment(PostgrestMap row) => Payment(
    id: row['id'] as String,
    method: PaymentMethod.values.byName(row['method'] as String),
    amountSyp: (row['amount'] as num).round(),
    status: PaymentStatus.values.byName(row['status'] as String),
    createdAt: SyriaTime.parse(row['created_at'] as String),
    updatedAt: SyriaTime.parse(row['updated_at'] as String),
  );

  /// Rejected and cancelled bookings hold none.
  static bool holdsSeats(PostgrestMap row) =>
      const {'pending', 'confirmed'}.contains(row['status']);

  /// The seats held by the pending and confirmed ones of a trip's bookings.
  static int takenSeats(Object? rows) => (rows! as List)
      .cast<PostgrestMap>()
      .where(holdsSeats)
      .fold(0, (sum, row) => sum + (row['passengers_count'] as int));

  /// In the order of their seats.
  static List<BookingPassenger> passengers(Object? rows) => [
    for (final row in (rows! as List).cast<PostgrestMap>())
      BookingPassenger(
        id: row['id'] as String,
        name: row['full_name'] as String,
        phone: row['phone'] as String,
        nationalId: row['national_id'] as String,
        seatNumber: row['seat_number'] as String?,
        isBoarded: row['is_boarded'] as bool,
      ),
  ]..sort((a, b) => compareSeats(a.seatNumber, b.seatNumber));

  /// A booking with the row of its trip, which not every reader may embed.
  static Booking booking(PostgrestMap row, PostgrestMap trip) {
    final cancellationRequestedAt = row['cancellation_requested_at'] as String?;
    return Booking(
      id: row['id'] as String,
      reference: bookingReference(row),
      source: BookingSource.values.byName(row['source'] as String),
      status: BookingStatus.values.byName(row['status'] as String),
      trip: BookingRows.trip(trip),
      passengers: passengers(row['passengers']),
      totalSyp: (row['total_amount'] as num).round(),
      payments: [
        for (final attempt in (row['payments'] as List).cast<PostgrestMap>())
          payment(attempt),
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
