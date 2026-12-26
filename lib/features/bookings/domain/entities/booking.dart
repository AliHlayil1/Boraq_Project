import '../../../trips/domain/entities/trip.dart' show TripStatus;

enum BookingStatus { pending, confirmed, rejected, cancelled }

/// Who made the booking: the customer in their app, or office staff.
enum BookingSource { customer, office }

enum PaymentMethod { cash, electronic }

enum PaymentStatus { pending, paid, failed, refunded }

/// One attempt to pay for a booking.
class Payment {
  const Payment({
    required this.id,
    required this.method,
    required this.amountSyp,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final PaymentMethod method;
  final int amountSyp;
  final PaymentStatus status;
  final DateTime createdAt;

  /// When it was paid, failed or refunded.
  final DateTime updatedAt;
}

class BookingPassenger {
  const BookingPassenger({
    required this.id,
    required this.name,
    required this.phone,
    required this.nationalId,
    required this.seatNumber,
    required this.isBoarded,
  });

  final String id;
  final String name;
  final String phone;
  final String nationalId;

  /// Null once a rejected or cancelled booking has released the seat.
  final String? seatNumber;
  final bool isBoarded;
}

/// The part of a trip that its bookings show.
class BookingTrip {
  const BookingTrip({
    required this.id,
    required this.reference,
    required this.origin,
    required this.destination,
    required this.departureAt,
    required this.status,
  });

  final String id;

  /// Shown to people, such as `#TRP-12`.
  final String reference;
  final String origin;
  final String destination;
  final DateTime departureAt;
  final TripStatus status;

  String get route => '$origin – $destination';
}

class Booking {
  const Booking({
    required this.id,
    required this.reference,
    required this.source,
    required this.status,
    required this.trip,
    required this.passengers,
    required this.totalSyp,
    required this.payments,
    required this.rejectionReason,
    required this.cancellationRequestedAt,
    required this.ticketToken,
    required this.createdAt,
  });

  final String id;

  /// Shown to people, such as `#BRQ-12`.
  final String reference;
  final BookingSource source;
  final BookingStatus status;
  final BookingTrip trip;

  /// By seat.
  final List<BookingPassenger> passengers;
  final int totalSyp;

  /// From first to last attempt.
  final List<Payment> payments;
  final String? rejectionReason;
  final DateTime? cancellationRequestedAt;

  /// What the QR code holds. It says nothing about the passengers.
  final String ticketToken;
  final DateTime createdAt;

  Payment? get lastPayment => payments.lastOrNull;

  bool get isPaid => lastPayment?.status == PaymentStatus.paid;

  /// Whether it still holds its seats.
  bool get isActive =>
      status == BookingStatus.pending || status == BookingStatus.confirmed;

  bool get _isTripAhead => trip.status == TripStatus.scheduled;

  bool get canBeConfirmed =>
      status == BookingStatus.pending && isPaid && _isTripAhead;

  bool get canBeRejected => status == BookingStatus.pending;

  /// Customers pay for their own bookings in their app.
  bool get canBePaidAtOffice =>
      source == BookingSource.office &&
      status == BookingStatus.pending &&
      !isPaid &&
      _isTripAhead;

  bool get hasCancellationRequest =>
      cancellationRequestedAt != null && isActive;

  /// Only a rejection refunds, so a paid booking under review must be
  /// rejected instead.
  bool get canApproveCancellation =>
      hasCancellationRequest && !(status == BookingStatus.pending && isPaid);

  bool canChangeSeats(DateTime now) =>
      source == BookingSource.office &&
      isActive &&
      _isTripAhead &&
      trip.departureAt.isAfter(now);

  /// Whether an assistant can scan its QR code.
  bool get hasValidTicket =>
      status == BookingStatus.confirmed &&
      (trip.status == TripStatus.scheduled ||
          trip.status == TripStatus.ongoing);

  /// Whether the company admin has something to decide.
  bool get needsReview => canBeConfirmed || hasCancellationRequest;

  /// Whether [query] occurs in the reference, trip or a passenger's details.
  bool matches(String query) => [
    reference,
    trip.reference,
    trip.route,
    for (final passenger in passengers) ...[
      passenger.name,
      passenger.phone,
      passenger.nationalId,
    ],
  ].join(' ').toLowerCase().contains(query.trim().toLowerCase());
}

class BookingsOverview {
  const BookingsOverview({
    required this.generatedAt,
    required this.isDemo,
    required this.bookings,
  });

  final DateTime generatedAt;

  /// Whether the values are samples rather than the company's own records.
  final bool isDemo;

  /// Bookings made in the chosen period, and older ones still open for review.
  final List<Booking> bookings;

  int count(Set<BookingStatus> statuses) =>
      bookings.where((booking) => statuses.contains(booking.status)).length;
}

/// Orders seat numbers as people read them: 2 before 10, and none last.
int compareSeats(String? a, String? b) {
  if (a == null || b == null) return (a == null ? 1 : 0) - (b == null ? 1 : 0);
  final (first, second) = (int.tryParse(a), int.tryParse(b));
  return first != null && second != null
      ? first.compareTo(second)
      : a.compareTo(b);
}
