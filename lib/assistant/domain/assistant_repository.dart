import 'assigned_trip.dart';

enum AssistantRefusal {
  /// The trip is no longer assigned to this account, or the account is off.
  notAllowed,

  /// The trip was already started, ended or cancelled.
  tripChanged,

  /// Unknown, not confirmed, cancelled, or of another assistant's trip.
  ticketInvalid,
  alreadyBoarded,
}

class AssistantRefusedException implements Exception {
  const AssistantRefusedException(this.refusal);

  final AssistantRefusal refusal;

  @override
  String toString() => 'AssistantRefusedException: ${refusal.name}';
}

/// Refused changes are reported as [AssistantRefusedException].
abstract interface class AssistantRepository {
  Future<AssignedTrips> loadTrips();

  /// The confirmed passengers of a trip, by seat.
  Future<List<TripPassenger>> loadPassengers(String tripId);

  Future<void> startTrip(String tripId);

  Future<void> endTrip(String tripId);

  /// Reads the booking behind the [code] of a ticket.
  Future<ScannedBooking> scanTicket(String code);

  Future<void> boardPassenger(String passengerId);
}
