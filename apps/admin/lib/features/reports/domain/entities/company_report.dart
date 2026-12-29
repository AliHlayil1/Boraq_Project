import 'package:boraq_shared/core/formatting/percent.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart'
    show BookingTrip;
import 'package:boraq_shared/features/trips/domain/entities/trip.dart'
    show TripStatus;

/// What some trips earned, cost and carried.
class TripFigures {
  const TripFigures({
    this.trips = 0,
    this.bookings = 0,
    this.passengers = 0,
    this.seats = 0,
    this.revenueSyp = 0,
    this.expensesSyp = 0,
  });

  /// Without cancelled ones. The same holds for [seats].
  final int trips;

  /// Pending and confirmed bookings, which hold seats.
  final int bookings;
  final int passengers;
  final int seats;

  /// Paid and not refunded, also when the booking was cancelled later.
  final int revenueSyp;
  final int expensesSyp;

  int get netSyp => revenueSyp - expensesSyp;

  int get occupancyPercent => percentOf(passengers, seats);

  TripFigures operator +(TripFigures other) => TripFigures(
    trips: trips + other.trips,
    bookings: bookings + other.bookings,
    passengers: passengers + other.passengers,
    seats: seats + other.seats,
    revenueSyp: revenueSyp + other.revenueSyp,
    expensesSyp: expensesSyp + other.expensesSyp,
  );
}

class TripReport {
  TripReport({
    required this.trip,
    required int bookings,
    required int passengers,
    required int seats,
    required int revenueSyp,
    required int expensesSyp,
  }) : figures = trip.status == TripStatus.cancelled
           // It took place for nobody, but may still have cost something.
           ? TripFigures(revenueSyp: revenueSyp, expensesSyp: expensesSyp)
           : TripFigures(
               trips: 1,
               bookings: bookings,
               passengers: passengers,
               seats: seats,
               revenueSyp: revenueSyp,
               expensesSyp: expensesSyp,
             );

  final BookingTrip trip;
  final TripFigures figures;

  /// Whether [query] occurs in the reference or route.
  bool matches(String query) => '${trip.reference} ${trip.route}'
      .toLowerCase()
      .contains(query.trim().toLowerCase());
}

typedef RouteReport = ({String route, TripFigures figures});

class CompanyReport {
  const CompanyReport({required this.isDemo, required this.trips});

  /// Whether the values are samples rather than the company's own records.
  final bool isDemo;

  /// Trips departing in the period, newest first.
  final List<TripReport> trips;

  TripFigures get total =>
      trips.fold(const TripFigures(), (sum, trip) => sum + trip.figures);

  /// By revenue, highest first. Each direction is a route of its own.
  List<RouteReport> get routes {
    final figures = <String, TripFigures>{};
    for (final entry in trips) {
      figures[entry.trip.route] =
          (figures[entry.trip.route] ?? const TripFigures()) + entry.figures;
    }
    return [
      for (final MapEntry(:key, :value) in figures.entries)
        (route: key, figures: value),
    ]..sort((a, b) => b.figures.revenueSyp.compareTo(a.figures.revenueSyp));
  }
}
