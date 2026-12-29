import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';

/// A payment with the booking it belongs to.
class PaymentRecord {
  const PaymentRecord({
    required this.payment,
    required this.bookingReference,
    required this.route,
    required this.passengerName,
  });

  final Payment payment;
  final String bookingReference;
  final String route;

  /// The first passenger, who stands for the booking.
  final String passengerName;

  /// Whether [query] occurs in the payment id, booking, route or passenger.
  bool matches(String query) =>
      '${payment.id} $bookingReference $route $passengerName'
          .toLowerCase()
          .contains(query.trim().toLowerCase());
}

class PaymentsOverview {
  const PaymentsOverview({required this.isDemo, required this.records});

  /// Whether the values are samples rather than the company's own records.
  final bool isDemo;

  /// Newest first.
  final List<PaymentRecord> records;

  int total(PaymentStatus status) => records
      .where((record) => record.payment.status == status)
      .fold(0, (sum, record) => sum + record.payment.amountSyp);
}
