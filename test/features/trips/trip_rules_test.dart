import 'package:boraq_project/features/trips/domain/entities/trip.dart';
import 'package:boraq_project/features/trips/domain/entities/trip_draft.dart';
import 'package:boraq_project/features/trips/domain/entities/trips_overview.dart';
import 'package:boraq_project/features/trips/domain/use_cases/add_trip_expense.dart';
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

  test('today is summed up from the trips themselves', () async {
    final summary = (await repository.loadTrips()).summary;
    // The cancelled trip counts nowhere: 122 of 162 seats are booked.
    expect(summary.tripCount, 4);
    expect(summary.ongoing, 1);
    expect(summary.completed, 0);
    expect(summary.occupancyPercent, 75);
    expect(TripsSummary.of(const []).occupancyPercent, 0);
  });

  test('cities are fixed once seats are booked', () async {
    final update = UpdateTrip(repository);
    final booked = await trip('#TRP-401');
    await expectLater(
      update(booked, change(booked, destination: 'حمص')),
      throwsA(isA<TripRuleException>()),
    );
    await repository.scheduleTrip(TripDraft.fromTrip(booked));
    final empty = await trip('#TRP-406');
    await update(empty, change(empty, destination: 'حمص'));
    expect((await trip(empty.reference)).destination, 'حمص');
  });

  test('expenses are validated and kept', () async {
    final add = AddTripExpense(repository);
    TripExpense expense({String type = 'وقود', int amount = 1000}) =>
        TripExpense(
          type: type,
          amountSyp: amount,
          description: 'ديزل',
          recordedOn: DateTime(2026, 12, 25),
        );
    final base = await trip('#TRP-402');
    expect(base.expenses, isEmpty);
    for (final invalid in [expense(type: ' '), expense(amount: 0)]) {
      await expectLater(add(base, invalid), throwsA(isA<TripRuleException>()));
    }
    await add(base, expense());
    await add(base, expense(amount: 500));
    await CancelTrip(repository)(base);
    expect((await trip('#TRP-402')).expenses.map((e) => e.amountSyp), [
      1000,
      500,
    ]);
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
