import 'package:reactive_forms/reactive_forms.dart';

import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking_draft.dart';

/// The controls of a new office booking.
class BookingForm {
  BookingForm() {
    addPassenger();
  }

  static const trip = 'trip';
  static const method = 'method';
  static const name = 'name';
  static const phone = 'phone';
  static const nationalId = 'nationalId';

  /// Holds a seat number, or null for any free seat.
  static const seat = 'seat';

  final passengers = FormArray<Map<String, Object?>>([]);
  late final group = FormGroup({
    trip: FormControl<BookableTrip>(validators: [Validators.required]),
    method: FormControl<PaymentMethod>(value: PaymentMethod.cash),
    'passengers': passengers,
  });

  BookableTrip? get chosenTrip => group.control(trip).value as BookableTrip?;

  bool get canAddPassenger =>
      passengers.controls.length < BookingDraft.maxPassengers;

  void addPassenger() => passengers.add(
    FormGroup({
      for (final field in [name, phone, nationalId])
        field: FormControl<String>(validators: [Validators.required]),
      seat: FormControl<String>(),
    }),
  );

  void removePassenger(int index) => passengers.removeAt(index);

  Iterable<AbstractControl<Object?>> get _seats => passengers.controls.map(
    (passenger) => (passenger as FormGroup).control(seat),
  );

  Set<String> get chosenSeats => {
    for (final control in _seats) ?control.value as String?,
  };

  /// Gives [number] to the first passenger without a seat, or takes it back.
  /// Once everyone has a seat, the last passenger moves.
  void toggleSeat(String number) {
    final seats = _seats.toList();
    final holder = seats.where((seat) => seat.value == number).firstOrNull;
    if (holder != null) {
      holder.value = null;
      return;
    }
    (seats.where((seat) => seat.value == null).firstOrNull ?? seats.last)
            .value =
        number;
  }

  /// Takes back the chosen seats in [numbers], or all of them.
  void clearSeats([Set<String>? numbers]) {
    for (final seat in _seats) {
      if (numbers == null || numbers.contains(seat.value)) seat.value = null;
    }
  }

  /// The form must be valid.
  BookingDraft get draft => BookingDraft(
    trip: chosenTrip!,
    method: group.control(method).value as PaymentMethod,
    passengers: [
      for (final control in passengers.controls)
        if (control as FormGroup case final passenger)
          PassengerDraft(
            name: passenger.control(name).value as String,
            phone: passenger.control(phone).value as String,
            nationalId: passenger.control(nationalId).value as String,
            seatNumber: passenger.control(seat).value as String?,
          ),
    ],
  );

  void dispose() => group.dispose();
}
