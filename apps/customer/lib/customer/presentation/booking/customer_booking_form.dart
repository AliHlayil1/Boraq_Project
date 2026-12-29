import 'package:reactive_forms/reactive_forms.dart';

import 'package:boraq_shared/features/bookings/domain/entities/booking_draft.dart';

/// The seats and passengers of a new booking. Passengers follow the seats:
/// the first chosen seat belongs to the first passenger, and so on.
class CustomerBookingForm {
  static const name = 'name';
  static const phone = 'phone';
  static const nationalId = 'nationalId';

  final _passengers = FormArray<Map<String, Object?>>([]);
  late final group = FormGroup({'passengers': _passengers});

  final _seats = <String>[];
  var _automaticCount = 1;
  var _isAutomatic = false;

  /// The chosen numbers; unused while seats are given automatically.
  List<String> get seats => List.unmodifiable(_seats);

  /// Whether the system picks the seats.
  bool get isAutomatic => _isAutomatic;

  int get count => _isAutomatic ? _automaticCount : _seats.length;

  int get passengerCount => _passengers.controls.length;

  FormGroup passengerAt(int index) => _passengers.controls[index] as FormGroup;

  void setAutomatic(bool value) => _isAutomatic = value;

  void setAutomaticCount(int value) => _automaticCount = value;

  /// Takes or gives back a seat. Returns false when the booking is full.
  bool toggleSeat(String number) {
    if (_seats.remove(number)) return true;
    if (_seats.length == BookingDraft.maxPassengers) return false;
    _seats.add(number);
    return true;
  }

  /// Gives back the seats that someone else took meanwhile.
  void dropSeats(Set<String> taken) => _seats.removeWhere(taken.contains);

  /// Makes one form per seat, keeping what was already entered.
  void syncPassengers() {
    while (passengerCount > count) {
      _passengers.removeAt(passengerCount - 1);
    }
    while (passengerCount < count) {
      _passengers.add(
        FormGroup({
          for (final field in const [name, phone, nationalId])
            field: FormControl<String>(validators: [_required]),
        }),
      );
    }
  }

  /// Removes a passenger together with their seat.
  void removePassenger(int index) {
    _passengers.removeAt(index);
    if (_isAutomatic) {
      _automaticCount--;
    } else {
      _seats.removeAt(index);
    }
  }

  static final _required = Validators.delegate(
    (control) => (control.value as String? ?? '').trim().isEmpty
        ? {ValidationMessage.required: true}
        : null,
  );

  String? seatOf(int index) => _isAutomatic ? null : _seats[index];

  /// The form must be valid.
  List<PassengerDraft> get drafts => [
    for (var index = 0; index < passengerCount; index++)
      PassengerDraft(
        name: passengerAt(index).control(name).value as String,
        phone: passengerAt(index).control(phone).value as String,
        nationalId: passengerAt(index).control(nationalId).value as String,
        seatNumber: seatOf(index),
      ),
  ];

  void dispose() => group.dispose();
}
