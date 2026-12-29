import 'package:boraq_shared/features/trips/domain/entities/trip.dart';

typedef DriverContact = ({String name, String phone});

/// A trip as its assistant sees it.
class AssignedTrip {
  const AssignedTrip({
    required this.id,
    required this.reference,
    required this.origin,
    required this.destination,
    required this.departureAt,
    required this.arrivalAt,
    required this.status,
    required this.busName,
    required this.busPlate,
    required this.driver,
    required this.restStops,
    this.startedAt,
    this.endedAt,
  });

  final String id;

  /// Shown to people, such as `#TRP-12`.
  final String reference;
  final String origin;
  final String destination;
  final DateTime departureAt;
  final DateTime arrivalAt;
  final TripStatus status;
  final String busName;
  final String busPlate;
  final DriverContact driver;

  /// In travel order.
  final List<RestStop> restStops;
  final DateTime? startedAt;
  final DateTime? endedAt;

  /// Tickets are valid only before the trip ends.
  bool get acceptsPassengers =>
      status == TripStatus.scheduled || status == TripStatus.ongoing;

  bool departsOn(DateTime day) =>
      departureAt.year == day.year &&
      departureAt.month == day.month &&
      departureAt.day == day.day;
}

/// Every trip of one assistant at one moment.
class AssignedTrips {
  AssignedTrips({
    required this.generatedAt,
    required this.isDemo,
    required Iterable<AssignedTrip> trips,
  }) : trips = List.unmodifiable(
         trips.toList()..sort((a, b) => a.departureAt.compareTo(b.departureAt)),
       );

  final DateTime generatedAt;

  /// Whether the values are samples rather than real trips.
  final bool isDemo;

  /// By departure, earliest first.
  final List<AssignedTrip> trips;

  /// The trip to work on: the one under way, else the next one from today on,
  /// else the latest one that was never started.
  AssignedTrip? get current {
    final today = DateTime(
      generatedAt.year,
      generatedAt.month,
      generatedAt.day,
    );
    final scheduled = _with(TripStatus.scheduled);
    return _with(TripStatus.ongoing).firstOrNull ??
        scheduled
            .where((trip) => !trip.departureAt.isBefore(today))
            .firstOrNull ??
        scheduled.lastOrNull;
  }

  /// The other trips that are still to be finished.
  List<AssignedTrip> get upcoming {
    final current = this.current;
    return [
      for (final trip in trips)
        if (trip.acceptsPassengers && trip.id != current?.id) trip,
    ];
  }

  /// Completed and cancelled trips, latest first.
  List<AssignedTrip> get past => [
    for (final trip in trips.reversed)
      if (!trip.acceptsPassengers) trip,
  ];

  int get todayCount => trips
      .where(
        (trip) =>
            trip.status != TripStatus.cancelled && trip.departsOn(generatedAt),
      )
      .length;

  AssignedTrip? byId(String id) =>
      trips.where((trip) => trip.id == id).firstOrNull;

  Iterable<AssignedTrip> _with(TripStatus status) =>
      trips.where((trip) => trip.status == status);
}

/// Someone with a confirmed booking.
class TripPassenger {
  const TripPassenger({
    required this.id,
    required this.name,
    required this.seat,
    required this.isBoarded,
  });

  final String id;
  final String name;
  final String seat;
  final bool isBoarded;

  TripPassenger boarded() =>
      TripPassenger(id: id, name: name, seat: seat, isBoarded: true);

  /// Seat 2 comes before seat 10.
  static int bySeat(TripPassenger a, TripPassenger b) {
    final (first, second) = (int.tryParse(a.seat), int.tryParse(b.seat));
    return first != null && second != null
        ? first.compareTo(second)
        : a.seat.compareTo(b.seat);
  }
}

/// What a valid ticket stands for: one booking and all its passengers.
class ScannedBooking {
  const ScannedBooking({required this.tripId, required this.passengers});

  final String tripId;
  final List<TripPassenger> passengers;
}
