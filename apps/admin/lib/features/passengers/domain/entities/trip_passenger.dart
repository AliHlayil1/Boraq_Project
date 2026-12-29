import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';

enum BoardingStatus { waiting, boarded }

/// A passenger with a seat on a trip, and the booking that holds it.
class TripPassenger {
  const TripPassenger({
    required this.passenger,
    required this.trip,
    required this.bookingReference,
    required this.bookingStatus,
  });

  final BookingPassenger passenger;
  final BookingTrip trip;
  final String bookingReference;

  /// Pending or confirmed; other bookings hold no seats.
  final BookingStatus bookingStatus;

  BoardingStatus get boarding =>
      passenger.isBoarded ? BoardingStatus.boarded : BoardingStatus.waiting;

  /// Whether [query] occurs in the passenger's details or the booking.
  bool matches(String query) =>
      '${passenger.name} ${passenger.phone} ${passenger.nationalId} '
              '$bookingReference'
          .toLowerCase()
          .contains(query.trim().toLowerCase());
}

/// The passengers of the trips that depart on one day.
class PassengersOverview {
  const PassengersOverview({
    required this.generatedAt,
    required this.isDemo,
    required this.trips,
    required this.passengers,
  });

  final DateTime generatedAt;

  /// Whether the values are samples rather than the company's own records.
  final bool isDemo;

  /// Every trip of the day, by departure, also those without passengers.
  final List<BookingTrip> trips;

  /// By trip, then by seat.
  final List<TripPassenger> passengers;
}
