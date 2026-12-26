import 'trip.dart';

/// The governorate capitals trips run between.
const syrianCities = [
  'دمشق',
  'حلب',
  'حمص',
  'حماة',
  'اللاذقية',
  'طرطوس',
  'إدلب',
  'دير الزور',
  'الرقة',
  'الحسكة',
  'درعا',
  'السويداء',
  'القنيطرة',
];

/// Everything the trips screen shows for one company at one moment.
class TripsOverview {
  const TripsOverview({
    required this.generatedAt,
    required this.isDemo,
    required this.trips,
    required this.cities,
    required this.buses,
    required this.drivers,
    required this.assistants,
  });

  final DateTime generatedAt;

  /// Whether the values are samples rather than the company's own records.
  final bool isDemo;

  /// Every trip, or those of today and the day that was asked for.
  final List<Trip> trips;
  final List<String> cities;
  final List<TripBus> buses;
  final List<TripStaff> drivers;
  final List<TripStaff> assistants;

  /// Totals for the trips departing today.
  TripsSummary get summary =>
      TripsSummary.of(trips.where((trip) => trip.departsOn(generatedAt)));
}

class TripsSummary {
  const TripsSummary({
    required this.tripCount,
    required this.ongoing,
    required this.completed,
    required this.occupancyPercent,
  });

  /// Sums up [trips], leaving out the cancelled ones.
  factory TripsSummary.of(Iterable<Trip> trips) {
    final active = [
      for (final trip in trips)
        if (trip.status != TripStatus.cancelled) trip,
    ];
    int count(TripStatus status) =>
        active.where((trip) => trip.status == status).length;
    final seats = active.fold(0, (sum, trip) => sum + trip.bus.seatCount);
    final booked = active.fold(0, (sum, trip) => sum + trip.bookedSeats);
    return TripsSummary(
      tripCount: active.length,
      ongoing: count(TripStatus.ongoing),
      completed: count(TripStatus.completed),
      occupancyPercent: seats == 0 ? 0 : (booked * 100 / seats).round(),
    );
  }

  final int tripCount;
  final int ongoing;
  final int completed;
  final int occupancyPercent;
}
