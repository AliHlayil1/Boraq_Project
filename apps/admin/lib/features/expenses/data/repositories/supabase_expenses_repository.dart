import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:boraq_shared/core/data/fetch_all.dart';
import 'package:boraq_shared/core/time/boraq_period.dart';
import 'package:boraq_shared/core/time/syria_time.dart';
import 'package:boraq_shared/features/bookings/data/booking_rows.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart'
    show BookingTrip;
import 'package:boraq_shared/features/trips/domain/entities/trip.dart'
    show TripExpense;

import '../../domain/entities/expense_record.dart';
import '../../domain/repositories/expenses_repository.dart';

/// The signed-in company's expenses, as the database's access rules allow.
class SupabaseExpensesRepository implements ExpensesRepository {
  const SupabaseExpensesRepository(this._client, {this._now = SyriaTime.now});

  final SupabaseClient _client;
  final DateTime Function() _now;

  @override
  Future<ExpensesOverview> loadExpenses(BoraqPeriod period) async {
    final now = _now();
    final range = period.endingOn(now);
    final rows = await fetchAll(
      () => _client
          .from('expenses')
          .select(
            'id,type,amount,description,recorded_on,'
            'trip:trips(${BookingRows.tripColumns})',
          )
          .gte('recorded_on', _date(range.from))
          .lt('recorded_on', _date(range.to))
          .order('recorded_on', ascending: false)
          .order('created_at', ascending: false)
          .order('id', ascending: true),
    );
    return ExpensesOverview(
      generatedAt: now,
      isDemo: false,
      records: [
        for (final row in rows)
          ExpenseRecord(
            id: row['id'] as String,
            trip: BookingRows.trip(row['trip'] as PostgrestMap),
            expense: TripExpense(
              type: row['type'] as String,
              amountSyp: (row['amount'] as num).round(),
              description: row['description'] as String,
              recordedOn: DateTime.parse(row['recorded_on'] as String),
            ),
          ),
      ],
    );
  }

  @override
  Future<List<BookingTrip>> loadTrips(DateTime day) async {
    final range = BoraqPeriod.today.endingOn(day);
    final rows = await _client
        .from('trips')
        .select(BookingRows.tripColumns)
        .gte('departure_time', SyriaTime.toTimestamp(range.from))
        .lt('departure_time', SyriaTime.toTimestamp(range.to))
        .order('departure_time', ascending: true);
    return [for (final row in rows) BookingRows.trip(row)];
  }

  @override
  Future<void> addExpense(String tripId, TripExpense expense) =>
      _client.from('expenses').insert({
        ..._values(expense),
        'trip_id': tripId,
        'recorded_on': _date(expense.recordedOn),
      });

  @override
  Future<void> updateExpense(String expenseId, TripExpense expense) async =>
      _requireRow(
        await _client
            .from('expenses')
            .update(_values(expense))
            .eq('id', expenseId)
            .select('id'),
      );

  @override
  Future<void> deleteExpense(String expenseId) async => _requireRow(
    await _client.from('expenses').delete().eq('id', expenseId).select('id'),
  );

  /// Rows the caller may not change are skipped without an error.
  static void _requireRow(PostgrestList rows) {
    if (rows.isEmpty) throw const ExpenseNotFoundException();
  }

  static Map<String, Object> _values(TripExpense expense) => {
    'type': expense.type.trim(),
    'amount': expense.amountSyp,
    'description': expense.description.trim(),
  };

  static String _date(DateTime day) => day.toIso8601String().substring(0, 10);
}
