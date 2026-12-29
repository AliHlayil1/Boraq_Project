import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/navigation/admin_destination.dart';
import 'package:boraq_shared/core/navigation/search_query.dart';

import '../data/trips_repository_provider.dart';

import 'package:boraq_shared/features/trips/domain/entities/trip.dart';

import '../domain/entities/trip_draft.dart';

import 'package:boraq_shared/features/trips/domain/entities/trips_overview.dart';

import '../domain/repositories/trips_repository.dart';
import '../domain/use_cases/add_trip_expense.dart';
import '../domain/use_cases/cancel_trip.dart';
import '../domain/use_cases/load_trips.dart';
import '../domain/use_cases/schedule_trip.dart';
import '../domain/use_cases/update_trip.dart';

/// What the table shows. Null means any day, any status and any city.
typedef TripsFilter = ({DateTime? day, TripStatus? status, String? city});

final tripsFilterProvider =
    NotifierProvider.autoDispose<TripsFilterController, TripsFilter>(
      TripsFilterController.new,
    );

class TripsFilterController extends Notifier<TripsFilter> {
  @override
  TripsFilter build() => (day: null, status: null, city: null);

  /// Null shows every day.
  void showDay(DateTime? day) =>
      state = (day: day, status: state.status, city: state.city);

  void showStatus(TripStatus? status) =>
      state = (day: state.day, status: status, city: state.city);

  void showCity(String? city) =>
      state = (day: state.day, status: state.status, city: city);

  /// Drops every filter, so that none hides a trip.
  void clear() => state = (day: null, status: null, city: null);
}

final tripsProvider =
    AsyncNotifierProvider.autoDispose<TripsController, TripsOverview>(
      TripsController.new,
    );

/// Loads every trip or the chosen day, again whenever the choice changes, and
/// changes trips.
class TripsController extends AsyncNotifier<TripsOverview> {
  TripsRepository get _repository => ref.read(tripsRepositoryProvider);

  @override
  Future<TripsOverview> build() {
    final day = ref.watch(tripsFilterProvider.select((filter) => filter.day));
    return LoadTrips(ref.watch(tripsRepositoryProvider))(day: day);
  }

  Future<void> schedule(TripDraft draft) async {
    await ScheduleTrip(_repository)(draft);
    if (!ref.mounted) return;
    ref.read(tripsFilterProvider.notifier).clear();
    await _reload();
  }

  Future<void> change(Trip trip, TripDraft draft) async {
    await UpdateTrip(_repository)(trip, draft);
    await _reload();
  }

  Future<void> cancel(Trip trip) async {
    await CancelTrip(_repository)(trip);
    await _reload();
  }

  Future<void> addExpense(Trip trip, TripExpense expense) async {
    await AddTripExpense(_repository)(trip, expense);
    await _reload();
  }

  Future<void> _reload() async {
    if (!ref.mounted) return;
    ref.invalidateSelf();
    try {
      await future;
    } catch (_) {
      // The change was saved; the screen itself shows that loading failed.
    }
  }
}

/// The trips left by the filter and the search: from today on, soonest first,
/// then the past ones, latest first.
final visibleTripsProvider = Provider.autoDispose<List<Trip>>((ref) {
  final overview = ref.watch(tripsProvider).value;
  if (overview == null) return const [];
  final (:day, :status, :city) = ref.watch(tripsFilterProvider);
  final query = ref.watch(searchQueryProvider(AdminDestination.trips));
  final now = overview.generatedAt;
  final today = DateTime(now.year, now.month, now.day);
  final trips = [
    for (final trip in overview.trips)
      if ((day == null || trip.departsOn(day)) &&
          (status == null || trip.status == status) &&
          (city == null || trip.serves(city)) &&
          trip.matches(query))
        trip,
  ]..sort((a, b) => a.departureAt.compareTo(b.departureAt));
  final past = trips.where((trip) => trip.departureAt.isBefore(today)).toList();
  return [...trips.skip(past.length), ...past.reversed];
});
