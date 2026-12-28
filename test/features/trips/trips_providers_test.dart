import 'dart:async';

import 'package:boraq_project/core/navigation/admin_destination.dart';
import 'package:boraq_project/core/navigation/search_query.dart';
import 'package:boraq_project/features/trips/data/trips_repository_provider.dart';
import 'package:boraq_project/features/trips/domain/entities/trip.dart';
import 'package:boraq_project/features/trips/domain/entities/trip_draft.dart';
import 'package:boraq_project/features/trips/domain/entities/trips_overview.dart';
import 'package:boraq_project/features/trips/presentation/trips_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_trips_repository.dart';

void main() {
  late TestTripsRepository repository;
  late ProviderContainer container;

  ProviderContainer open(TestTripsRepository repository) {
    final container = ProviderContainer.test(
      overrides: [tripsRepositoryProvider.overrideWithValue(repository)],
      retry: (_, _) => null,
    );
    // Stands in for the open screen.
    container.listen(visibleTripsProvider, (_, _) {});
    return container;
  }

  setUp(() async {
    repository = TestTripsRepository();
    container = open(repository);
    await container.read(tripsProvider.future);
  });

  TripsController trips() => container.read(tripsProvider.notifier);
  TripsFilterController filters() =>
      container.read(tripsFilterProvider.notifier);
  TripsOverview overview() => container.read(tripsProvider).requireValue;
  void search(String query) => container
      .read(searchQueryProvider(AdminDestination.trips).notifier)
      .change(query);
  List<String> references() => container
      .read(visibleTripsProvider)
      .map((trip) => trip.reference)
      .toList();

  TripDraft draftOn(DateTime day) => TripDraft(
    origin: 'دمشق',
    destination: 'حلب',
    departureAt: day.add(const Duration(hours: 9)),
    arrivalAt: day.add(const Duration(hours: 13)),
    bus: overview().buses.last,
    driver: overview().drivers.last,
    assistant: overview().assistants.last,
    priceSyp: 150000,
  );

  test('status, city and search filters combine', () {
    filters().showCity('حلب');
    expect(references(), ['#TRP-401', '#TRP-396']);
    filters().showStatus(TripStatus.cancelled);
    expect(references(), ['#TRP-396']);
    search('خالد');
    expect(references(), isEmpty);
    filters().showStatus(null);
    search(' trp-401 ');
    expect(references(), ['#TRP-401']);
  });

  test('trips of every day are shown, the coming ones first', () async {
    await trips().schedule(draftOn(DateTime(2026, 12, 23)));
    await trips().schedule(draftOn(DateTime(2026, 12, 24)));
    await trips().schedule(draftOn(DateTime(2027, 1, 5)));
    expect(references(), [
      '#TRP-398',
      '#TRP-401',
      '#TRP-402',
      '#TRP-396',
      '#TRP-405',
      '#TRP-408',
      '#TRP-407',
      '#TRP-406',
    ]);
    // The summary still counts today only.
    expect(overview().summary.tripCount, 4);
  });

  test('a new trip is shown despite earlier filters', () async {
    filters()
      ..showDay(DateTime(2026, 12, 25))
      ..showStatus(TripStatus.cancelled)
      ..showCity('إدلب');
    await trips().schedule(draftOn(DateTime(2026, 12, 27)));
    expect(references(), hasLength(6));
    expect(references(), contains('#TRP-406'));
    expect(overview().summary.tripCount, 4);

    filters().showDay(DateTime(2026, 12, 27));
    await container.read(tripsProvider.future);
    expect(references(), ['#TRP-406']);

    filters().showDay(DateTime(2026, 12, 25));
    await container.read(tripsProvider.future);
    expect(references(), hasLength(5));
  });

  test('scheduling and cancelling today update the summary', () async {
    await trips().schedule(draftOn(DateTime(2026, 12, 25)));
    expect(overview().summary.tripCount, 5);
    final added = container.read(visibleTripsProvider).first;
    await trips().cancel(added);
    expect(overview().summary.tripCount, 4);
    expect(
      container.read(visibleTripsProvider).first.status,
      TripStatus.cancelled,
    );
  });

  test('a saved trip is not reported as failed when reloading fails', () async {
    final draft = draftOn(DateTime(2026, 12, 25));
    repository.failsToLoad = true;
    await trips().schedule(draft);
    expect(container.read(tripsProvider).hasError, isTrue);

    repository.failsToLoad = false;
    container.invalidate(tripsProvider);
    await container.read(tripsProvider.future);
    expect(references(), contains('#TRP-406'));
  });

  test('a slow answer for an earlier day is ignored', () async {
    final slow = _DelayedTrips();
    final other = open(slow);
    final filters = other.read(tripsFilterProvider.notifier);
    filters.showDay(DateTime(2026, 12, 24));
    await other.pump();
    filters.showDay(DateTime(2026, 12, 27));
    await other.pump();
    expect(slow.days, [null, DateTime(2026, 12, 24), DateTime(2026, 12, 27)]);

    slow.answers.last.complete();
    final shown = await other.read(tripsProvider.future);
    slow.answers[0].complete();
    slow.answers[1].complete();
    await pumpEventQueue();
    expect(other.read(tripsProvider).value, same(shown));
  });
}

class _DelayedTrips extends TestTripsRepository {
  final days = <DateTime?>[];
  final answers = <Completer<void>>[];

  @override
  Future<TripsOverview> loadTrips({DateTime? day}) async {
    days.add(day);
    final answer = Completer<void>();
    answers.add(answer);
    await answer.future;
    return super.loadTrips(day: day);
  }
}
