import 'package:boraq_shared/core/time/boraq_period.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking_draft.dart';

/// Refused changes are reported as [BookingRefusedException].
abstract interface class BookingsRepository {
  /// Bookings made in [period], plus older ones still open for review.
  Future<BookingsOverview> loadBookings(BoraqPeriod period);

  /// Trips that have not left yet, soonest first.
  Future<List<BookableTrip>> loadBookableTrips();

  Future<TripSeats> loadSeats(String tripId);

  Future<void> createBooking(BookingDraft draft);

  Future<void> confirmBooking(String bookingId);

  /// Refunds the booking in full if it was paid.
  Future<void> rejectBooking(String bookingId, String reason);

  Future<void> resolveCancellation(String bookingId, {required bool approve});

  /// Runs the mock electronic payment of an office booking.
  Future<void> payBooking(String bookingId, {required bool succeeds});

  Future<void> changeSeat(String passengerId, String seatNumber);
}
