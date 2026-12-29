import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/data/reload_after_change.dart';
import 'package:boraq_shared/core/navigation/admin_destination.dart';
import 'package:boraq_shared/core/navigation/search_query.dart';
import 'package:boraq_shared/core/time/boraq_period.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart'
    show BookingTrip;
import 'package:boraq_shared/features/trips/domain/entities/trip.dart'
    show TripExpense;

import '../data/expenses_repository_provider.dart';
import '../domain/entities/expense_record.dart';
import '../domain/repositories/expenses_repository.dart';

final expensesProvider =
    AsyncNotifierProvider.autoDispose<ExpensesController, ExpensesOverview>(
      ExpensesController.new,
    );

class ExpensesController extends AsyncNotifier<ExpensesOverview>
    with ReloadAfterChange {
  ExpensesRepository get _repository => ref.read(expensesRepositoryProvider);

  @override
  Future<ExpensesOverview> build() => ref
      .watch(expensesRepositoryProvider)
      .loadExpenses(ref.watch(periodProvider(AdminDestination.expenses)));

  Future<void> add(String tripId, TripExpense expense) =>
      change(() => _repository.addExpense(tripId, expense));

  Future<void> save(ExpenseRecord record, TripExpense expense) =>
      change(() => _repository.updateExpense(record.id, expense));

  Future<void> delete(ExpenseRecord record) =>
      change(() => _repository.deleteExpense(record.id));
}

/// The trips of one day, to choose from in the form.
final expenseTripsProvider = FutureProvider.autoDispose
    .family<List<BookingTrip>, DateTime>(
      (ref, day) => ref.watch(expensesRepositoryProvider).loadTrips(day),
    );

/// The expenses left by the search.
final visibleExpensesProvider = Provider.autoDispose<List<ExpenseRecord>>((
  ref,
) {
  final query = ref.watch(searchQueryProvider(AdminDestination.expenses));
  return [
    for (final record
        in ref.watch(expensesProvider).value?.records ??
            const <ExpenseRecord>[])
      if (record.matches(query)) record,
  ];
});
