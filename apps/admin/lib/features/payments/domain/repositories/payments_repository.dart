import 'package:boraq_shared/core/time/boraq_period.dart';

import '../entities/payment_record.dart';

/// Payments change only through their bookings.
abstract interface class PaymentsRepository {
  /// Payments started in [period].
  Future<PaymentsOverview> loadPayments(BoraqPeriod period);
}
