import 'package:boraq_shared/core/time/boraq_period.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart'
    show BookingTrip;
import 'package:boraq_shared/features/trips/domain/entities/trip.dart'
    show TripExpense, TripStatus;

import '../../domain/entities/expense_record.dart';
import '../../domain/repositories/expenses_repository.dart';

/// Keeps sample expenses in memory for the demo app.
class DemoExpensesRepository implements ExpensesRepository {
  DemoExpensesRepository({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  late final DateTime _start = _clock();
  var _nextId = 100;

  late final _trips = [
    _trip(398, 'دمشق', 'طرطوس', 0, 12),
    _trip(401, 'دمشق', 'حلب', 0, 14),
    _trip(391, 'حلب', 'حمص', 1, 9),
  ];

  late final List<ExpenseRecord> _records = [
    _sample(4, _trips[0], 'وقود', 1450000, 'تعبئة ديزل من محطة البرامكة'),
    _sample(3, _trips[0], 'رسوم', 280000, 'رسوم انطلاق من الكراج'),
    _sample(2, _trips[2], 'وقود', 1180000, 'تعبئة ديزل من محطة حمص'),
    _sample(1, _trips[2], 'بدلات', 420000, 'بدل طعام لطاقم الرحلة'),
  ];

  BookingTrip _trip(
    int number,
    String origin,
    String destination,
    int daysAgo,
    int hour,
  ) => BookingTrip(
    id: 'trip-$number',
    reference: '#TRP-$number',
    origin: origin,
    destination: destination,
    departureAt: DateTime(
      _start.year,
      _start.month,
      _start.day - daysAgo,
      hour,
    ),
    status: daysAgo > 0 ? TripStatus.completed : TripStatus.scheduled,
  );

  static ExpenseRecord _sample(
    int number,
    BookingTrip trip,
    String type,
    int amountSyp,
    String description,
  ) => ExpenseRecord(
    id: 'expense-$number',
    trip: trip,
    expense: TripExpense(
      type: type,
      amountSyp: amountSyp,
      description: description,
      recordedOn: trip.departureAt,
    ),
  );

  @override
  Future<ExpensesOverview> loadExpenses(BoraqPeriod period) async {
    final now = _clock();
    final range = period.endingOn(now);
    return ExpensesOverview(
      generatedAt: now,
      isDemo: true,
      records: [
        for (final record in _records)
          if (!record.expense.recordedOn.isBefore(range.from)) record,
      ],
    );
  }

  @override
  Future<List<BookingTrip>> loadTrips(DateTime day) async => [
    for (final trip in _trips)
      if (trip.departureAt.year == day.year &&
          trip.departureAt.month == day.month &&
          trip.departureAt.day == day.day)
        trip,
  ];

  @override
  Future<void> addExpense(String tripId, TripExpense expense) async =>
      _records.insert(
        0,
        ExpenseRecord(
          id: 'expense-${_nextId++}',
          trip: _trips.firstWhere((trip) => trip.id == tripId),
          expense: expense,
        ),
      );

  @override
  Future<void> updateExpense(String expenseId, TripExpense expense) async {
    final index = _records.indexWhere((record) => record.id == expenseId);
    _records[index] = ExpenseRecord(
      id: expenseId,
      trip: _records[index].trip,
      expense: expense,
    );
  }

  @override
  Future<void> deleteExpense(String expenseId) async =>
      _records.removeWhere((record) => record.id == expenseId);
}
