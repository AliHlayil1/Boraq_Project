import 'package:boraq_shared/features/trips/domain/entities/trip.dart';

enum TripDraftIssue {
  sameCities,
  arrivalNotAfterDeparture,
  priceNotPositive,
  restStopIncomplete,
}

/// What the administrator enters to schedule or edit a trip.
class TripDraft {
  const TripDraft({
    required this.origin,
    required this.destination,
    required this.departureAt,
    required this.arrivalAt,
    required this.bus,
    required this.driver,
    required this.assistant,
    required this.priceSyp,
    this.restStops = const [],
  });

  TripDraft.fromTrip(Trip trip)
    : origin = trip.origin,
      destination = trip.destination,
      departureAt = trip.departureAt,
      arrivalAt = trip.arrivalAt,
      bus = trip.bus,
      driver = trip.driver,
      assistant = trip.assistant,
      priceSyp = trip.priceSyp,
      restStops = trip.restStops;

  final String origin;
  final String destination;
  final DateTime departureAt;
  final DateTime arrivalAt;
  final TripBus bus;
  final TripStaff driver;
  final TripStaff assistant;
  final int priceSyp;

  /// In travel order.
  final List<RestStop> restStops;

  Set<TripDraftIssue> get issues => check(
    origin: origin,
    destination: destination,
    departureAt: departureAt,
    arrivalAt: arrivalAt,
    priceSyp: priceSyp,
    restStops: restStops,
  );

  /// The rules on their own, so a form can apply them before it is complete.
  static Set<TripDraftIssue> check({
    required String origin,
    required String destination,
    required DateTime departureAt,
    required DateTime arrivalAt,
    required int priceSyp,
    required List<RestStop> restStops,
  }) => {
    if (origin == destination) TripDraftIssue.sameCities,
    if (!arrivalAt.isAfter(departureAt))
      TripDraftIssue.arrivalNotAfterDeparture,
    if (priceSyp <= 0) TripDraftIssue.priceNotPositive,
    if (restStops.any((stop) => !stop.isValid))
      TripDraftIssue.restStopIncomplete,
  };
}

/// Why the server refused a change. The company's data may have changed since
/// the screen was loaded.
enum TripRefusal {
  notAllowed,
  busUnavailable,
  driverUnavailable,
  assistantUnavailable,
  departureInPast,
  tripNotScheduled,
  tripHasBookings,
}

class TripRefusedException implements Exception {
  const TripRefusedException(this.refusal);

  final TripRefusal refusal;

  @override
  String toString() => 'TripRefusedException: ${refusal.name}';
}

/// Raised when a change would break a trip rule.
class TripRuleException implements Exception {
  const TripRuleException(this.message);

  final String message;

  @override
  String toString() => 'TripRuleException: $message';
}
