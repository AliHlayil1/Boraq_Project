import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:boraq_shared/core/data/fetch_all.dart';
import 'package:boraq_shared/core/time/boraq_period.dart';
import 'package:boraq_shared/core/time/syria_time.dart';
import 'package:boraq_shared/features/bookings/data/booking_rows.dart';

import '../../domain/entities/payment_record.dart';
import '../../domain/repositories/payments_repository.dart';

/// The signed-in company's payments, as the database's access rules allow.
class SupabasePaymentsRepository implements PaymentsRepository {
  const SupabasePaymentsRepository(this._client, {this._now = SyriaTime.now});

  final SupabaseClient _client;
  final DateTime Function() _now;

  @override
  Future<PaymentsOverview> loadPayments(BoraqPeriod period) async {
    final range = period.endingOn(_now());
    final rows = await fetchAll(
      () => _client
          .from('payments')
          .select(
            '${BookingRows.paymentColumns},'
            'booking:bookings(number,trip:trips(${BookingRows.tripColumns}),'
            'passengers(${BookingRows.passengerColumns}))',
          )
          .gte('created_at', SyriaTime.toTimestamp(range.from))
          .lt('created_at', SyriaTime.toTimestamp(range.to))
          .order('created_at', ascending: false)
          .order('id', ascending: true),
    );
    return PaymentsOverview(
      isDemo: false,
      records: [for (final row in rows) _record(row)],
    );
  }

  static PaymentRecord _record(PostgrestMap row) {
    final booking = row['booking'] as PostgrestMap;
    return PaymentRecord(
      payment: BookingRows.payment(row),
      bookingReference: BookingRows.bookingReference(booking),
      route: BookingRows.trip(booking['trip'] as PostgrestMap).route,
      passengerName: BookingRows.passengers(booking['passengers']).first.name,
    );
  }
}
