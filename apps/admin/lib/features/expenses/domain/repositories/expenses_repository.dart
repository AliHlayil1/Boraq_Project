import 'package:boraq_shared/core/time/boraq_period.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart'
    show BookingTrip;
import 'package:boraq_shared/features/trips/domain/entities/trip.dart'
    show TripExpense;

import '../entities/expense_record.dart';

abstract interface class ExpensesRepository {
  /// Expenses recorded in [period].
  Future<ExpensesOverview> loadExpenses(BoraqPeriod period);

  /// The trips departing on [day], for choosing the one an expense belongs to.
  Future<List<BookingTrip>> loadTrips(DateTime day);

  Future<void> addExpense(String tripId, TripExpense expense);

  /// Corrects an expense. It stays with its trip.
  Future<void> updateExpense(String expenseId, TripExpense expense);

  Future<void> deleteExpense(String expenseId);
}
