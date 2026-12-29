import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking_draft.dart';
import 'package:boraq_shared/features/trips/domain/entities/trip.dart';

/// A trip as customers see it: offered to everyone, or booked by this one.
class CustomerTrip {
  const CustomerTrip({
    required this.trip,
    required this.companyId,
    required this.companyName,
    this.companyPhone,
    required this.busName,
    required this.busPlate,
    required this.arrivalAt,
    required this.priceSyp,
    required this.seats,
  });

  final BookingTrip trip;
  final String companyId;
  final String companyName;

  /// Known for booked trips only.
  final String? companyPhone;
  final String busName;
  final String busPlate;

  /// The bus's name and plate. Each part is isolated, so that Latin letters in
  /// the name do not reorder the plate.
  String get busLabel => '\u2068$busName\u2069 • \u2068$busPlate\u2069';

  final DateTime arrivalAt;
  final int priceSyp;
  final TripSeats seats;

  String get id => trip.id;
}

/// A trip with its breaks, in travel order.
class TripDetails {
  const TripDetails({required this.trip, required this.restStops});

  final CustomerTrip trip;
  final List<RestStop> restStops;
}

class TravelCompany {
  const TravelCompany({
    required this.id,
    required this.name,
    required this.city,
  });

  final String id;
  final String name;
  final String? city;
}

/// What to look for; null leaves that part open.
typedef TripSearch = ({
  String? origin,
  String? destination,
  DateTime? day,
  String? companyId,
});

/// One of the customer's own bookings, with the trip it is for.
class CustomerBooking {
  const CustomerBooking({required this.booking, required this.trip});

  final Booking booking;
  final CustomerTrip trip;

  String get id => booking.id;

  bool get _isTripAhead => trip.trip.status == TripStatus.scheduled;

  /// Whether the customer still has to travel. A trip nobody started counts
  /// until it should have arrived.
  bool isUpcoming(DateTime now) =>
      booking.isActive &&
      (trip.trip.status == TripStatus.ongoing ||
          (_isTripAhead && trip.arrivalAt.isAfter(now)));

  /// Office bookings are paid at the office.
  bool get canBePaid =>
      booking.source == BookingSource.customer &&
      booking.status == BookingStatus.pending &&
      !booking.isPaid &&
      _isTripAhead;

  bool canChangeSeats(DateTime now) =>
      booking.isActive && _isTripAhead && trip.trip.departureAt.isAfter(now);

  bool get canRequestCancellation =>
      booking.isActive &&
      _isTripAhead &&
      booking.cancellationRequestedAt == null;

  /// Whether the company got the payment and has yet to answer.
  bool get awaitsReview =>
      booking.status == BookingStatus.pending && booking.isPaid;
}

/// The coming bookings, soonest first.
List<CustomerBooking> upcomingBookings(
  Iterable<CustomerBooking> bookings,
  DateTime now,
) => bookings.where((booking) => booking.isUpcoming(now)).toList()
  ..sort((a, b) => a.trip.trip.departureAt.compareTo(b.trip.trip.departureAt));

/// The finished, refused and cancelled ones, latest first.
List<CustomerBooking> pastBookings(
  Iterable<CustomerBooking> bookings,
  DateTime now,
) => bookings.where((booking) => !booking.isUpcoming(now)).toList()
  ..sort((a, b) => b.trip.trip.departureAt.compareTo(a.trip.trip.departureAt));
