import 'package:boraq_project/features/trips/domain/entities/trip.dart';
import 'package:boraq_project/features/trips/domain/entities/trip_draft.dart';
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

  test('summary matches the design', () {
    final summary = controller.overview!.summary;
    expect(summary.scheduledToday, 42);
    expect(summary.enRoute, 14);
  });

  test('phase, city and search filters combine', () {
    controller.filterByCity('حلب');
    expect(references(), ['#TRP-401', '#TRP-396']);
    controller.filterByPhase(TripPhase.cancelled);
    expect(references(), ['#TRP-396']);
    controller.search('خالد');
    expect(references(), isEmpty);
    controller
      ..filterByPhase(null)
      ..search(' trp-401 ');
    expect(references(), ['#TRP-401']);
  });

  test('a new trip is shown on its own day despite earlier filters', () async {
    controller
      ..filterByPhase(TripPhase.cancelled)
      ..filterByCity('إدلب');
    final trip = await controller.schedule(draftOn(DateTime(2026, 12, 27)));
    expect(trip.reference, '#TRP-406');
    expect(references(), ['#TRP-406']);
    expect(controller.overview!.summary.scheduledToday, 42);

    controller.showDay(DateTime(2026, 12, 25));
    expect(references(), hasLength(5));
  });

  test('scheduling and cancelling today update the summary', () async {
    final trip = await controller.schedule(draftOn(DateTime(2026, 12, 25)));
    expect(controller.overview!.summary.scheduledToday, 43);
    await controller.cancel(trip);
    expect(controller.overview!.summary.scheduledToday, 42);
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

  test('does not notify after being disposed mid-load', () async {
    final other = TripsController(repository);
    final pending = other.load();
    other.dispose();
    await pending;
  });
}
