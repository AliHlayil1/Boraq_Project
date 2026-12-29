import 'package:boraq_shared/features/bookings/domain/entities/booking.dart'
    show BookingTrip;
import 'package:boraq_shared/features/trips/domain/entities/trip.dart'
    show TripExpense;

/// An expense with the trip it belongs to.
class ExpenseRecord {
  const ExpenseRecord({
    required this.id,
    required this.trip,
    required this.expense,
  });

  final String id;
  final BookingTrip trip;
  final TripExpense expense;

  /// Whether [query] occurs in the type, description or trip.
  bool matches(String query) =>
      '${expense.type} ${expense.description} ${trip.reference} ${trip.route}'
          .toLowerCase()
          .contains(query.trim().toLowerCase());
}

class ExpensesOverview {
  const ExpensesOverview({
    required this.generatedAt,
    required this.isDemo,
    required this.records,
  });

  final DateTime generatedAt;

  /// Whether the values are samples rather than the company's own records.
  final bool isDemo;

  /// Newest first.
  final List<ExpenseRecord> records;

  int get totalSyp =>
      records.fold(0, (sum, record) => sum + record.expense.amountSyp);

  int get tripCount => {for (final record in records) record.trip.id}.length;

  /// The type with the highest total, or null without expenses.
  ({String type, int totalSyp})? get largestType {
    final totals = <String, int>{};
    for (final ExpenseRecord(:expense) in records) {
      totals[expense.type] = (totals[expense.type] ?? 0) + expense.amountSyp;
    }
    ({String type, int totalSyp})? largest;
    for (final MapEntry(:key, :value) in totals.entries) {
      if (value > (largest?.totalSyp ?? 0)) {
        largest = (type: key, totalSyp: value);
      }
    }
    return largest;
  }
}

/// The access rules skipped the change: the expense is gone or not theirs.
class ExpenseNotFoundException implements Exception {
  const ExpenseNotFoundException();

  @override
  String toString() => 'ExpenseNotFoundException';
}
