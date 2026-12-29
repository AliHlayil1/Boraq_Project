import 'package:boraq_shared/core/time/boraq_period.dart';

import '../../../bookings/domain/repositories/bookings_repository.dart';
import '../../domain/entities/payment_record.dart';
import '../../domain/repositories/payments_repository.dart';

/// The payments of the demo app's sample bookings.
class DemoPaymentsRepository implements PaymentsRepository {
  const DemoPaymentsRepository(this._bookings);

  final BookingsRepository _bookings;

  @override
  Future<PaymentsOverview> loadPayments(BoraqPeriod period) async {
    final overview = await _bookings.loadBookings(period);
    return PaymentsOverview(
      isDemo: true,
      records: [
        for (final booking in overview.bookings)
          for (final payment in booking.payments)
            PaymentRecord(
              payment: payment,
              bookingReference: booking.reference,
              route: booking.trip.route,
              passengerName: booking.passengers.first.name,
            ),
      ],
    );
  }
}
