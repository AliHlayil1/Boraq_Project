import 'trip.dart';

/// Everything the trips screen shows for one company at one moment.
class TripsOverview {
  const TripsOverview({
    required this.generatedAt,
    required this.isDemo,
    required this.summary,
    required this.trips,
    required this.routes,
    required this.cities,
    required this.buses,
    required this.drivers,
    required this.assistants,
  });

  final DateTime generatedAt;

  /// Whether the values are samples rather than the company's own records.
  final bool isDemo;
  final TripsSummary summary;

  /// Trips departing today or later.
  final List<Trip> trips;
  final List<TripRoute> routes;
  final List<String> cities;
  final List<TripBus> buses;
  final List<TripStaff> drivers;
  final List<TripStaff> assistants;
}

class TripsSummary {
  const TripsSummary({
    required this.scheduledToday,
    required this.enRoute,
    required this.activeRoutes,
    required this.occupancyPercent,
  });

  final int scheduledToday;
  final int enRoute;
  final int activeRoutes;
  final int occupancyPercent;
}

/// An approved route with its standard duration and price.
class TripRoute {
  const TripRoute({
    required this.origin,
    required this.destination,
    required this.distanceKm,
    required this.duration,
    required this.tripsPerDay,
    required this.priceSyp,
  });

  final String origin;
  final String destination;
  final int distanceKm;
  final Duration duration;
  final int tripsPerDay;
  final int priceSyp;

  /// Whether this route joins the two cities, in either direction.
  bool connects(String from, String to) =>
      (origin == from && destination == to) ||
      (origin == to && destination == from);
}
