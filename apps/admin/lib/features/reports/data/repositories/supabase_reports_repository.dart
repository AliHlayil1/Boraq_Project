import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:boraq_shared/core/data/fetch_all.dart';
import 'package:boraq_shared/core/time/boraq_period.dart';
import 'package:boraq_shared/core/time/syria_time.dart';
import 'package:boraq_shared/features/bookings/data/booking_rows.dart';

import '../../domain/entities/company_report.dart';
import '../../domain/repositories/reports_repository.dart';

/// The signed-in company's report, as the database's access rules allow.
class SupabaseReportsRepository implements ReportsRepository {
  const SupabaseReportsRepository(this._client, {this._now = SyriaTime.now});

  final SupabaseClient _client;
  final DateTime Function() _now;

  @override
  Future<CompanyReport> loadReport(BoraqPeriod period) async {
    final range = period.endingOn(_now());
    final rows = await fetchAll(
      () => _client
          .from('trips')
          .select(
            '${BookingRows.tripColumns},seats:seat_layout->seats,'
            'bookings(status,passengers_count,payments(amount,status)),'
            'expenses(amount)',
          )
          .gte('departure_time', SyriaTime.toTimestamp(range.from))
          .lt('departure_time', SyriaTime.toTimestamp(range.to))
          .order('departure_time', ascending: false)
          .order('id', ascending: true),
    );
    return CompanyReport(
      isDemo: false,
      trips: [for (final row in rows) _trip(row)],
    );
  }

  static TripReport _trip(PostgrestMap row) {
    final bookings = (row['bookings'] as List).cast<PostgrestMap>();
    return TripReport(
      trip: BookingRows.trip(row),
      bookings: bookings.where(BookingRows.holdsSeats).length,
      passengers: BookingRows.takenSeats(bookings),
      seats: (row['seats'] as List).length,
      revenueSyp: _sum([
        for (final booking in bookings)
          for (final payment
              in (booking['payments'] as List).cast<PostgrestMap>())
            if (payment['status'] == 'paid') payment,
      ]),
      expensesSyp: _sum((row['expenses'] as List).cast<PostgrestMap>()),
    );
  }

  static int _sum(List<PostgrestMap> rows) =>
      rows.fold(0, (sum, row) => sum + (row['amount'] as num).round());
}
