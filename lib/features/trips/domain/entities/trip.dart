/// The trip lifecycle defined by the SRS.
enum TripStatus { scheduled, ongoing, completed, cancelled }

class TripBus {
  const TripBus({
    required this.id,
    required this.plate,
    required this.name,
    required this.seatCount,
  });

  final String id;
  final String plate;
  final String name;
  final int seatCount;

  /// Records loaded at different times are the same when their ids match.
  @override
  bool operator ==(Object other) => other is TripBus && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// A driver or an assistant.
class TripStaff {
  const TripStaff({required this.id, required this.name});

  final String id;
  final String name;

  /// Records loaded at different times are the same when their ids match.
  @override
  bool operator ==(Object other) => other is TripStaff && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// A break on the way; passengers cannot board or leave there.
class RestStop {
  const RestStop({required this.name, required this.duration});

  final String name;
  final Duration duration;

  bool get isValid => name.trim().isNotEmpty && duration > Duration.zero;
}

class TripExpense {
  const TripExpense({
    required this.type,
    required this.amountSyp,
    required this.description,
    required this.recordedOn,
  });

  final String type;
  final int amountSyp;
  final String description;
  final DateTime recordedOn;

  bool get isValid =>
      type.trim().isNotEmpty && description.trim().isNotEmpty && amountSyp > 0;
}

class Trip {
  const Trip({
    required this.id,
    required this.reference,
    required this.origin,
    required this.destination,
    required this.departureAt,
    required this.arrivalAt,
    required this.bus,
    required this.driver,
    required this.assistant,
    required this.bookedSeats,
    required this.priceSyp,
    required this.restStops,
    required this.expenses,
    required this.status,
  });

  final String id;

  /// Shown to people, such as `#TRP-12`.
  final String reference;
  final String origin;
  final String destination;
  final DateTime departureAt;
  final DateTime arrivalAt;
  final TripBus bus;
  final TripStaff driver;
  final TripStaff assistant;
  final int bookedSeats;
  final int priceSyp;

  /// In travel order.
  final List<RestStop> restStops;
  final List<TripExpense> expenses;
  final TripStatus status;

  /// Only trips that have not started can be edited or cancelled.
  bool get isEditable => status == TripStatus.scheduled;

  bool get hasBookings => bookedSeats > 0;

  double get occupancy => bookedSeats / bus.seatCount;

  bool departsOn(DateTime day) =>
      departureAt.year == day.year &&
      departureAt.month == day.month &&
      departureAt.day == day.day;

  bool serves(String city) => origin == city || destination == city;

  /// Whether [query] occurs in the reference, route, bus or driver.
  bool matches(String query) =>
      '$reference $origin – $destination ${bus.plate} ${bus.name} '
              '${driver.name}'
          .toLowerCase()
          .contains(query.trim().toLowerCase());
}
