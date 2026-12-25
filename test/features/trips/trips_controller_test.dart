import 'dart:async';

import 'package:boraq_project/features/trips/domain/entities/trip.dart';
import 'package:boraq_project/features/trips/domain/entities/trip_draft.dart';
import 'package:boraq_project/features/trips/domain/entities/trips_overview.dart';
import 'package:boraq_project/features/trips/presentation/trips_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_trips_repository.dart';

void main() {
  late TestTripsRepository repository;
  late TripsController controller;

  setUp(() async {
    repository = TestTripsRepository();
    controller = TripsController(repository);
    await controller.load();
  });
  tearDown(() => controller.dispose());

  List<String> references() =>
      controller.visibleTrips.map((trip) => trip.reference).toList();

  TripDraft draftOn(DateTime day) {
    final overview = controller.overview!;
    return TripDraft(
      origin: 'دمشق',
      destination: 'حلب',
      departureAt: day.add(const Duration(hours: 9)),
      arrivalAt: day.add(const Duration(hours: 13)),
      bus: overview.buses.last,
      driver: overview.drivers.last,
      assistant: overview.assistants.last,
      priceSyp: 150000,
    );
  }

  test('status, city and search filters combine', () {
    controller.filterByCity('حلب');
    expect(references(), ['#TRP-401', '#TRP-396']);
    controller.filterByStatus(TripStatus.cancelled);
    expect(references(), ['#TRP-396']);
    controller.search('خالد');
    expect(references(), isEmpty);
    controller
      ..filterByStatus(null)
      ..search(' trp-401 ');
    expect(references(), ['#TRP-401']);
  });

  test('a new trip is shown on its own day despite earlier filters', () async {
    controller
      ..filterByStatus(TripStatus.cancelled)
      ..filterByCity('إدلب');
    await controller.schedule(draftOn(DateTime(2026, 12, 27)));
    expect(references(), ['#TRP-406']);
    expect(controller.overview!.summary.tripCount, 4);

    await controller.showDay(DateTime(2026, 12, 25));
    expect(references(), hasLength(5));
  });

  test('scheduling and cancelling today update the summary', () async {
    await controller.schedule(draftOn(DateTime(2026, 12, 25)));
    expect(controller.overview!.summary.tripCount, 5);
    await controller.cancel(controller.visibleTrips.first);
    expect(controller.overview!.summary.tripCount, 4);
    expect(controller.visibleTrips.first.status, TripStatus.cancelled);
  });

  test('a saved trip is not reported as failed when reloading fails', () async {
    repository.failsToLoad = true;
    await controller.schedule(draftOn(DateTime(2026, 12, 25)));
    expect(controller.status, TripsLoadStatus.failure);

    repository.failsToLoad = false;
    await controller.load();
    expect(controller.status, TripsLoadStatus.ready);
    expect(references(), contains('#TRP-406'));
  });

  test('a slow answer for an earlier day is ignored', () async {
    final slow = _DelayedTrips();
    final other = TripsController(slow);
    addTearDown(other.dispose);
    final first = other.showDay(DateTime(2026, 12, 24));
    final second = other.showDay(DateTime(2026, 12, 27));
    slow.answers[1].complete();
    await second;
    final shown = other.overview;
    slow.answers[0].complete();
    await first;
    expect(other.overview, same(shown));
    expect(slow.days, [DateTime(2026, 12, 24), DateTime(2026, 12, 27)]);
  });

  test('does not notify after being disposed mid-load', () async {
    final other = TripsController(repository);
    final pending = other.load();
    other.dispose();
    await pending;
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
