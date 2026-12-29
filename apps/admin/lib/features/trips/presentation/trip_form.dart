import 'dart:async';

import 'package:reactive_forms/reactive_forms.dart';

import 'package:boraq_shared/features/trips/domain/entities/trip.dart';

import '../domain/entities/trip_draft.dart';

import 'package:boraq_shared/features/trips/domain/entities/trips_overview.dart';

/// How far back and ahead trips can be browsed, and ahead scheduled.
const tripPlanningHorizon = Duration(days: 365);

/// The controls and rules for scheduling a trip, or editing [trip].
class TripForm {
  TripForm({required TripsOverview overview, required DateTime day, this.trip})
    : _now = overview.generatedAt {
    final trip = this.trip;
    final departureAt = trip?.departureAt ?? _proposedDeparture(day);
    group = FormGroup(
      {
        origin: FormControl<String>(
          value: trip?.origin ?? overview.cities[0],
          disabled: areCitiesLocked,
        ),
        destination: FormControl<String>(
          value: trip?.destination ?? overview.cities[1],
          disabled: areCitiesLocked,
        ),
        departure: FormControl<DateTime>(value: departureAt),
        arrival: FormControl<DateTime>(
          value: trip?.arrivalAt ?? departureAt.add(const Duration(hours: 2)),
        ),
        bus: FormControl<TripBus>(
          value: trip?.bus,
          disabled: isEditing,
          validators: [Validators.required],
        ),
        driver: FormControl<TripStaff>(
          value: trip?.driver,
          disabled: isEditing,
          validators: [Validators.required],
        ),
        assistant: FormControl<TripStaff>(
          value: trip?.assistant,
          validators: [Validators.required],
        ),
        price: FormControl<int>(
          value: trip?.priceSyp,
          validators: [Validators.required, Validators.min(1)],
        ),
        restStops: FormArray<Map<String, Object?>>([
          for (final stop in trip?.restStops ?? const <RestStop>[])
            _restStop(stop),
        ]),
      },
      validators: [
        Validators.delegate((control) => _formErrors(control as FormGroup)),
      ],
    );
    _departures = _control<DateTime>(departure).valueChanges
        .listen(_keepTravelTime);
    _lastDeparture = departureAt;
  }

  static const origin = 'origin';
  static const destination = 'destination';
  static const departure = 'departure';
  static const arrival = 'arrival';
  static const bus = 'bus';
  static const driver = 'driver';
  static const assistant = 'assistant';
  static const price = 'price';
  static const restStops = 'restStops';
  static const stopName = 'name';
  static const stopMinutes = 'minutes';

  // Errors that concern the form rather than one control.
  static const sameCities = 'sameCities';
  static const arrivalTooEarly = 'arrivalTooEarly';
  static const departurePassed = 'departurePassed';

  final Trip? trip;
  final DateTime _now;
  late final FormGroup group;
  late final StreamSubscription<DateTime?> _departures;
  late DateTime _lastDeparture;

  bool get isEditing => trip != null;
  bool get areCitiesLocked => trip?.hasBookings ?? false;

  FormArray<Map<String, Object?>> get stops =>
      group.control(restStops) as FormArray<Map<String, Object?>>;

  void addStop() => stops.add(_restStop());

  void removeStop(int index) => stops.removeAt(index);

  /// What was entered; complete only while [group] is valid.
  TripDraft get draft => TripDraft(
    origin: _value(origin),
    destination: _value(destination),
    departureAt: _value(departure),
    arrivalAt: _value(arrival),
    bus: _value(bus),
    driver: _value(driver),
    assistant: _value(assistant),
    priceSyp: _value(price),
    restStops: [
      for (final stop in stops.controls.cast<FormGroup>())
        RestStop(
          name: (stop.control(stopName).value as String).trim(),
          duration: Duration(minutes: stop.control(stopMinutes).value as int),
        ),
    ],
  );

  void dispose() {
    _departures.cancel();
    group.dispose();
  }

  FormControl<T> _control<T>(String name) =>
      group.control(name) as FormControl<T>;

  T _value<T>(String name) => group.control(name).value as T;

  /// 18:30 on [day], or on the next possible day if that has passed.
  DateTime _proposedDeparture(DateTime day) {
    final first = day.isBefore(_now) ? _now : day;
    final departure = DateTime(first.year, first.month, first.day, 18, 30);
    return departure.isAfter(_now)
        ? departure
        : DateTime(first.year, first.month, first.day + 1, 18, 30);
  }

  /// Moves the arrival along with the departure.
  void _keepTravelTime(DateTime? departureAt) {
    if (departureAt == null) return;
    final arrivalControl = _control<DateTime>(arrival);
    arrivalControl.value = arrivalControl.value!.add(
      departureAt.difference(_lastDeparture),
    );
    _lastDeparture = departureAt;
  }

  Map<String, dynamic>? _formErrors(FormGroup form) {
    // Runs while the form is being created, before [group] is set.
    T valueOf<T>(String name) => form.control(name).value as T;
    final departureAt = valueOf<DateTime>(departure);
    final issues = TripDraft.check(
      origin: valueOf(origin),
      destination: valueOf(destination),
      departureAt: departureAt,
      arrivalAt: valueOf(arrival),
      priceSyp: 1,
      restStops: const [],
    );
    final errors = {
      if (issues.contains(TripDraftIssue.sameCities)) sameCities: true,
      if (issues.contains(TripDraftIssue.arrivalNotAfterDeparture))
        arrivalTooEarly: true,
      // A departure may stay in the past only if it was already saved so.
      if (!departureAt.isAfter(_now) && departureAt != trip?.departureAt)
        departurePassed: true,
    };
    return errors.isEmpty ? null : errors;
  }

  static FormGroup _restStop([RestStop? stop]) => FormGroup({
    stopName: FormControl<String>(
      value: stop?.name,
      validators: [Validators.required],
    ),
    stopMinutes: FormControl<int>(
      value: stop?.duration.inMinutes,
      validators: [Validators.required, Validators.min(1)],
    ),
  });
}
