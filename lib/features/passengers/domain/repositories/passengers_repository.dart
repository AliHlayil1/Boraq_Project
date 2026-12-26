import '../entities/trip_passenger.dart';

/// Passenger details never change after booking.
abstract interface class PassengersRepository {
  /// Passengers of the trips departing on [day], or today.
  Future<PassengersOverview> loadPassengers({DateTime? day});
}
