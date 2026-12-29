import 'package:boraq_project/features/bookings/domain/entities/booking.dart';
import 'package:boraq_project/features/bookings/domain/entities/booking_draft.dart';
import 'package:boraq_project/features/bookings/presentation/booking_form.dart';
import 'package:boraq_project/features/trips/domain/entities/trip.dart'
    show TripStatus;
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 12, 26, 14);

Booking _booking({
  BookingSource source = BookingSource.customer,
  BookingStatus status = BookingStatus.pending,
  PaymentStatus payment = PaymentStatus.paid,
  TripStatus trip = TripStatus.scheduled,
  Duration departsIn = const Duration(hours: 1),
  bool cancellationRequested = false,
}) => Booking(
  id: 'b',
  reference: '#BRQ-1',
  source: source,
  status: status,
  trip: BookingTrip(
    id: 't',
    reference: '#TRP-1',
    origin: 'دمشق',
    destination: 'حلب',
    departureAt: _now.add(departsIn),
    status: trip,
  ),
  passengers: const [],
  totalSyp: 1,
  payments: [
    Payment(
      id: 'p',
      method: PaymentMethod.electronic,
      amountSyp: 1,
      status: payment,
      createdAt: _now,
      updatedAt: _now,
    ),
  ],
  rejectionReason: null,
  cancellationRequestedAt: cancellationRequested ? _now : null,
  ticketToken: 'token',
  createdAt: _now,
);

void main() {
  test('only a paid pending booking on a coming trip can be confirmed', () {
    expect(_booking().canBeConfirmed, isTrue);
    expect(_booking(payment: PaymentStatus.pending).canBeConfirmed, isFalse);
    expect(_booking(trip: TripStatus.ongoing).canBeConfirmed, isFalse);
    expect(_booking(status: BookingStatus.confirmed).canBeConfirmed, isFalse);
  });

  test('a paid booking under review is rejected rather than cancelled', () {
    expect(
      _booking(cancellationRequested: true).canApproveCancellation,
      isFalse,
    );
    for (final booking in [
      _booking(cancellationRequested: true, status: BookingStatus.confirmed),
      _booking(cancellationRequested: true, payment: PaymentStatus.pending),
    ]) {
      expect(booking.canApproveCancellation, isTrue);
    }
    expect(
      _booking(
        cancellationRequested: true,
        status: BookingStatus.cancelled,
      ).hasCancellationRequest,
      isFalse,
    );
  });

  test(
    'the office takes payment and moves seats only for its own bookings',
    () {
      final office = _booking(
        source: BookingSource.office,
        payment: PaymentStatus.failed,
      );
      expect(office.canBePaidAtOffice, isTrue);
      expect(office.canChangeSeats(_now), isTrue);
      expect(
        office.canChangeSeats(_now.add(const Duration(hours: 2))),
        isFalse,
      );
      final customer = _booking(payment: PaymentStatus.failed);
      expect(customer.canBePaidAtOffice, isFalse);
      expect(customer.canChangeSeats(_now), isFalse);
    },
  );

  test('a ticket is valid while confirmed and the trip is not over', () {
    bool isValid(BookingStatus status, TripStatus trip) =>
        _booking(status: status, trip: trip).hasValidTicket;
    expect(isValid(BookingStatus.confirmed, TripStatus.scheduled), isTrue);
    expect(isValid(BookingStatus.confirmed, TripStatus.ongoing), isTrue);
    expect(isValid(BookingStatus.confirmed, TripStatus.cancelled), isFalse);
    expect(isValid(BookingStatus.pending, TripStatus.scheduled), isFalse);
  });

  test('seats sort as numbers, with released ones last', () {
    final seats = ['10', null, '2', 'A1']..sort(compareSeats);
    expect(seats.last, isNull);
    expect(seats.indexOf('2'), lessThan(seats.indexOf('10')));
  });

  test('chosen seats go to the passengers in turn', () {
    final form = BookingForm()..addPassenger();
    addTearDown(form.dispose);
    form
      ..toggleSeat('1')
      ..toggleSeat('2')
      // Everyone has a seat, so the last passenger moves.
      ..toggleSeat('3');
    expect(form.chosenSeats, {'1', '3'});
    form.toggleSeat('1');
    expect(form.chosenSeats, {'3'});
    form
      ..toggleSeat('5')
      ..clearSeats({'3'});
    expect(form.chosenSeats, {'5'});
  });

  test('a booking holds at most six passengers', () {
    final form = BookingForm();
    addTearDown(form.dispose);
    for (var i = 1; i < BookingDraft.maxPassengers; i++) {
      expect(form.canAddPassenger, isTrue);
      form.addPassenger();
    }
    expect(form.canAddPassenger, isFalse);
  });
}
