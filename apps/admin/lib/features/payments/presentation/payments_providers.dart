import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/navigation/admin_destination.dart';
import 'package:boraq_shared/core/navigation/search_query.dart';
import 'package:boraq_shared/core/time/boraq_period.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';

import '../data/payments_repository_provider.dart';
import '../domain/entities/payment_record.dart';

/// The status shown in the table, or null for all of them.
final paymentStatusFilterProvider =
    NotifierProvider.autoDispose<PaymentStatusFilter, PaymentStatus?>(
      PaymentStatusFilter.new,
    );

class PaymentStatusFilter extends Notifier<PaymentStatus?> {
  @override
  PaymentStatus? build() => null;

  void show(PaymentStatus? status) => state = status;
}

final paymentsProvider = FutureProvider.autoDispose<PaymentsOverview>(
  (ref) => ref
      .watch(paymentsRepositoryProvider)
      .loadPayments(ref.watch(periodProvider(AdminDestination.payments))),
);

/// The payments left by the filter and the search.
final visiblePaymentsProvider = Provider.autoDispose<List<PaymentRecord>>((
  ref,
) {
  final records =
      ref.watch(paymentsProvider).value?.records ?? const <PaymentRecord>[];
  final status = ref.watch(paymentStatusFilterProvider);
  final query = ref.watch(searchQueryProvider(AdminDestination.payments));
  return [
    for (final record in records)
      if ((status == null || record.payment.status == status) &&
          record.matches(query))
        record,
  ];
});
