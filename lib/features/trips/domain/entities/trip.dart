/// The trip lifecycle recorded by the system.
enum TripStatus { scheduled, ongoing, completed, cancelled }

/// Where a trip stands right now, as shown to the administrator.
enum TripPhase { boarding, onTime, enRoute, completed, cancelled }

class TripBus {
  const TripBus({
    required this.id,
    required this.plate,
    required this.model,
    required this.seatCount,
  });

  final String id;
  final String plate;
  final String model;
  final int seatCount;
}

/// A driver or an assistant.
class TripStaff {
  const TripStaff({required this.id, required this.name});

  final String id;
  final String name;
}

/// A break on the way; passengers cannot board or leave there.
class RestStop {
  const RestStop({required this.name, required this.duration});

  final String name;
  final Duration duration;

  bool get isValid => name.trim().isNotEmpty && duration > Duration.zero;
}

class Trip {
  const Trip({
    required this.reference,
    required this.origin,
    required this.destination,
    required this.distanceKm,
    required this.departureAt,
    required this.arrivalAt,
    required this.bus,
    required this.driver,
    required this.assistant,
    required this.bookedSeats,
    required this.priceSyp,
    required this.restStops,
    required this.status,
  });

  /// How long before departure passengers start boarding.
  static const boardingWindow = Duration(minutes: 30);

  final String reference;
  final String origin;
  final String destination;

  /// Null when the distance between the cities is not known.
  final int? distanceKm;
  final DateTime departureAt;
  final DateTime arrivalAt;
  final TripBus bus;
  final TripStaff driver;
  final TripStaff assistant;
  final int bookedSeats;
  final int priceSyp;

  /// In travel order.
  final List<RestStop> restStops;
  final TripStatus status;

  /// Only trips that have not started can be edited or cancelled.
  bool get isEditable => status == TripStatus.scheduled;

  double get occupancy => bookedSeats / bus.seatCount;

  TripPhase phaseAt(DateTime now) => switch (status) {
    TripStatus.ongoing => TripPhase.enRoute,
    TripStatus.completed => TripPhase.completed,
    TripStatus.cancelled => TripPhase.cancelled,
    TripStatus.scheduled =>
      now.isBefore(departureAt.subtract(boardingWindow))
          ? TripPhase.onTime
          : TripPhase.boarding,
  };

  bool departsOn(DateTime day) =>
      departureAt.year == day.year &&
      departureAt.month == day.month &&
      departureAt.day == day.day;

  bool serves(String city) => origin == city || destination == city;

  /// Whether [query] occurs in the reference, route, bus or driver.
  bool matches(String query) =>
      '$reference $origin – $destination ${bus.plate} ${bus.model} '
              '${driver.name}'
          .toLowerCase()
          .contains(query.trim().toLowerCase());
}
