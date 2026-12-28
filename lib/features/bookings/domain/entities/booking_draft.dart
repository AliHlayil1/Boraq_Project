import '../../../../core/seating/seat_layout.dart';
import 'booking.dart';

/// An upcoming trip that office staff can sell seats on.
class BookableTrip {
  const BookableTrip({required this.trip, required this.priceSyp});

  final BookingTrip trip;
  final int priceSyp;

  /// Records loaded at different times are the same when their ids match.
  @override
  bool operator ==(Object other) =>
      other is BookableTrip && other.trip.id == trip.id;

  @override
  int get hashCode => trip.id.hashCode;
}

/// The seats of one trip at one moment.
class TripSeats {
  const TripSeats({required this.layout, required this.taken});

  final SeatLayout layout;

  /// Numbers of the seats already sold.
  final Set<String> taken;

  int get freeCount => layout.seats.length - taken.length;
}

class PassengerDraft {
  const PassengerDraft({
    required this.name,
    required this.phone,
    required this.nationalId,
    required this.seatNumber,
  });

  final String name;
  final String phone;
  final String nationalId;

  /// Null asks for any free seat.
  final String? seatNumber;

  bool get isComplete =>
      name.trim().isNotEmpty &&
      phone.trim().isNotEmpty &&
      nationalId.trim().isNotEmpty;
}

/// An office booking on behalf of a customer.
class BookingDraft {
  const BookingDraft({
    required this.trip,
    required this.passengers,
    required this.method,
  });

  static const maxPassengers = 6;

  final BookableTrip trip;
  final List<PassengerDraft> passengers;
  final PaymentMethod method;

  bool get isValid {
    final seats = [for (final passenger in passengers) ?passenger.seatNumber];
    return passengers.isNotEmpty &&
        passengers.length <= maxPassengers &&
        passengers.every((passenger) => passenger.isComplete) &&
        seats.toSet().length == seats.length;
  }
}

enum BookingRefusal {
  notAllowed,

  /// The trip has left, was cancelled or cannot be booked.
  tripUnavailable,

  /// The platform stopped new bookings of the company.
  bookingsStopped,
  seatTaken,
  noSeatsLeft,

  /// Someone else has changed the booking in the meantime.
  bookingChanged,
  alreadyBoarded,
}

class BookingRefusedException implements Exception {
  const BookingRefusedException(this.refusal);

  final BookingRefusal refusal;

  @override
  String toString() => 'BookingRefusedException: ${refusal.name}';
}
