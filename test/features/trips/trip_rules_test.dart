import 'package:boraq_project/features/trips/domain/entities/trip.dart';
import 'package:boraq_project/features/trips/domain/entities/trip_draft.dart';
import 'package:boraq_project/features/trips/domain/use_cases/cancel_trip.dart';
import 'package:boraq_project/features/trips/domain/use_cases/schedule_trip.dart';
import 'package:boraq_project/features/trips/domain/use_cases/update_trip.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_trips_repository.dart';

void main() {
  late TestTripsRepository repository;
  setUp(() => repository = TestTripsRepository());

  Future<Trip> trip(String reference) async => (await repository.loadTrips())
      .trips
      .singleWhere((trip) => trip.reference == reference);

  TripDraft change(
    Trip trip, {
    String? destination,
    DateTime? arrivalAt,
    int? priceSyp,
    TripBus? bus,
    TripStaff? driver,
    List<RestStop>? restStops,
  }) => TripDraft(
    origin: trip.origin,
    destination: destination ?? trip.destination,
    departureAt: trip.departureAt,
    arrivalAt: arrivalAt ?? trip.arrivalAt,
    bus: bus ?? trip.bus,
    driver: driver ?? trip.driver,
    assistant: trip.assistant,
    priceSyp: priceSyp ?? trip.priceSyp,
    restStops: restStops ?? trip.restStops,
  );

  test('a scheduled trip boards during its last thirty minutes', () async {
    final scheduled = await trip('#TRP-401'); // Departs 14:30.
    TripPhase at(int hour, int minute) =>
        scheduled.phaseAt(DateTime(2026, 12, 25, hour, minute));
    expect(at(13, 59), TripPhase.onTime);
    expect(at(14, 0), TripPhase.boarding);
    expect(at(14, 40), TripPhase.boarding);
  });

  test('a draft reports every broken rule', () async {
    final base = await trip('#TRP-401');
    expect(TripDraft.fromTrip(base).issues, isEmpty);
    expect(
      change(
        base,
        destination: base.origin,
        arrivalAt: base.departureAt,
        priceSyp: 0,
        restStops: const [RestStop(name: ' ', duration: Duration(minutes: 5))],
      ).issues,
      TripDraftIssue.values.toSet(),
    );
  });

  test('a rest stop needs a name and a duration', () {
    const quarter = Duration(minutes: 15);
    expect(const RestStop(name: 'النبك', duration: quarter).isValid, isTrue);
    expect(const RestStop(name: ' ', duration: quarter).isValid, isFalse);
    expect(
      const RestStop(name: 'النبك', duration: Duration.zero).isValid,
      isFalse,
    );
  });

  test('cancelling keeps the rest stops', () async {
    await CancelTrip(repository)(await trip('#TRP-401'));
    expect((await trip('#TRP-401')).restStops.single.name, 'استراحة النبك');
  });

  test('an invalid trip is not scheduled', () async {
    final base = await trip('#TRP-401');
    await expectLater(
      ScheduleTrip(repository)(change(base, priceSyp: 0)),
      throwsA(isA<TripRuleException>()),
    );
    expect((await repository.loadTrips()).trips, hasLength(5));
  });

  test('bus and driver are fixed once assigned', () async {
    final overview = await repository.loadTrips();
    final base = await trip('#TRP-401');
    final update = UpdateTrip(repository);
    for (final draft in [
      change(base, bus: overview.buses.last),
      change(base, driver: overview.drivers.last),
      change(base, priceSyp: 0),
    ]) {
      await expectLater(update(base, draft), throwsA(isA<TripRuleException>()));
    }
    await update(base, change(base, priceSyp: 160000));
    expect((await trip('#TRP-401')).priceSyp, 160000);
  });

  test('only scheduled trips can be edited or cancelled', () async {
    for (final reference in ['#TRP-398', '#TRP-396']) {
      final fixed = await trip(reference);
      await expectLater(
        UpdateTrip(repository)(fixed, TripDraft.fromTrip(fixed)),
        throwsA(isA<TripRuleException>()),
      );
      await expectLater(
        CancelTrip(repository)(fixed),
        throwsA(isA<TripRuleException>()),
      );
    }
    await CancelTrip(repository)(await trip('#TRP-402'));
    expect((await trip('#TRP-402')).status, TripStatus.cancelled);
  });
}
