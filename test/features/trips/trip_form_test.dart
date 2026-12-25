import 'package:boraq_project/features/trips/domain/entities/trip.dart';
import 'package:boraq_project/features/trips/domain/entities/trips_overview.dart';
import 'package:boraq_project/features/trips/presentation/trip_form.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_trips_repository.dart';

void main() {
  late TripsOverview overview;
  setUp(() async => overview = await TestTripsRepository().loadTrips());

  TripForm formFor({Trip? trip, DateTime? day}) {
    final form = TripForm(
      overview: overview,
      day: day ?? overview.generatedAt,
      trip: trip,
    );
    addTearDown(form.dispose);
    return form;
  }

  void enter(TripForm form, String name, Object? value) =>
      form.group.control(name).value = value;

  test('a new trip is valid once its assignments and price are set', () {
    final form = formFor();
    expect(form.group.invalid, isTrue);
    enter(form, TripForm.bus, overview.buses.first);
    enter(form, TripForm.driver, overview.drivers.first);
    enter(form, TripForm.assistant, overview.assistants.first);
    enter(form, TripForm.price, 0);
    expect(form.group.invalid, isTrue);
    enter(form, TripForm.price, 1000);
    expect(form.group.valid, isTrue);
    expect(form.draft.departureAt, DateTime(2026, 12, 25, 18, 30));
    expect(form.draft.issues, isEmpty);

    form.addStop();
    expect(form.group.invalid, isTrue);
    form.removeStop(0);
    expect(form.group.valid, isTrue);
  });

  test('moving the departure keeps the travel time', () async {
    final form = formFor();
    enter(form, TripForm.departure, DateTime(2026, 12, 28, 9));
    await pumpEventQueue();
    expect(
      form.group.control(TripForm.arrival).value,
      DateTime(2026, 12, 28, 11),
    );
    enter(form, TripForm.arrival, DateTime(2026, 12, 28, 8));
    expect(form.group.errors, contains(TripForm.arrivalTooEarly));
  });

  test('an edited trip round-trips, with its fixed parts locked', () {
    final trip = overview.trips.first;
    final form = formFor(trip: trip);
    expect(form.group.valid, isTrue);
    expect(form.draft.bus, trip.bus);
    expect(form.draft.restStops.single.name, 'استراحة النبك');
    for (final name in [
      TripForm.bus,
      TripForm.driver,
      TripForm.origin,
      TripForm.destination,
    ]) {
      expect(form.group.control(name).disabled, isTrue, reason: name);
    }
  });

  test('the past is refused, unless the trip was already saved there', () {
    final form = formFor();
    enter(form, TripForm.departure, DateTime(2026, 12, 25, 9));
    expect(form.group.errors, contains(TripForm.departurePassed));
    final departed = overview.trips.firstWhere(
      (trip) => trip.departureAt.isBefore(overview.generatedAt),
    );
    expect(
      formFor(trip: departed).group.errors,
      isNot(contains(TripForm.departurePassed)),
    );
  });
}
