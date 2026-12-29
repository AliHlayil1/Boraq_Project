import 'package:boraq_shared/features/bookings/domain/entities/booking_draft.dart';
import 'package:boraq_shared/features/trips/domain/entities/trip.dart';

import 'customer_trip.dart';

/// Refused changes are reported as [BookingRefusedException].
abstract interface class CustomerRepository {
  /// Companies that take bookings, by name.
  Future<List<TravelCompany>> loadCompanies();

  /// The trips on offer, soonest first.
  Future<List<CustomerTrip>> searchTrips(TripSearch search);

  /// Null once the trip is no longer on offer.
  Future<TripDetails?> loadTrip(String tripId);

  /// The signed-in customer's own bookings.
  Future<List<CustomerBooking>> loadBookings();

  /// The breaks of a trip on offer or booked by the customer, in travel order.
  Future<List<RestStop>> loadRestStops(String tripId);

  /// Holds the seats, unpaid, and returns the booking's id.
  Future<String> createBooking(String tripId, List<PassengerDraft> passengers);

  /// Version 1 only simulates payments, so the caller decides the result.
  Future<void> payBooking(String bookingId, {required bool succeeds});

  Future<void> changeSeat(String passengerId, String seatNumber);

  /// The company decides on the request.
  Future<void> requestCancellation(String bookingId);
}
