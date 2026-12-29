import 'dart:convert';

import 'package:boraq_shared/core/seating/seat_layout.dart';
import 'package:boraq_shared/core/session/admin_session.dart';
import 'package:boraq_customer/customer/data/supabase_customer_repository.dart';
import 'package:boraq_customer/customer/domain/customer_trip.dart';
import 'package:boraq_shared/features/auth/data/repositories/supabase_auth_repository.dart';
import 'package:boraq_shared/features/auth/domain/repositories/auth_repository.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking_draft.dart';
import 'package:boraq_shared/features/trips/domain/entities/trip.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'package:boraq_test_support/fake_supabase.dart';

void main() {
  final layout = SeatLayout.fromTemplate(SeatTemplate.twoTwo, rows: 2);

  Map<String, Object?> tripRow(String id, {Map<String, Object?>? extra}) => {
    'id': id,
    'number': 12,
    'company_id': 'company-1',
    'company_name': 'شركة الشام',
    'bus_name': 'بولمان',
    'bus_plate': '204-د',
    'origin_city': 'دمشق',
    'destination_city': 'حلب',
    'departure_time': '2026-12-25T21:30:00+00:00',
    'arrival_time': '2026-12-26T02:00:00+00:00',
    'price_syp': 150000.0,
    'seat_layout': layout.toJson(),
    'reserved_seats': ['2', '5'],
    ...?extra,
  };

  Map<String, Object?> bookingRow(
    String id,
    String tripId, {
    String status = 'pending',
    List<Map<String, Object?>> payments = const [],
  }) => {
    'id': id,
    'trip_id': tripId,
    'number': 7,
    'source': 'customer',
    'status': status,
    'total_amount': 150000.0,
    'rejection_reason': null,
    'cancellation_requested_at': null,
    'qr_token': 'token-$id',
    'created_at': '2026-12-24T08:00:00+00:00',
    'passengers': <Object>[],
    'payments': payments,
  };

  Map<String, Object?> payment(String id, String status, String time) => {
    'id': id,
    'method': 'electronic',
    'amount': 150000.0,
    'status': status,
    'created_at': time,
    'updated_at': time,
  };

  late FakeSupabase server;
  late SupabaseCustomerRepository repository;
  setUp(() {
    server = FakeSupabase({
      'public_trips': [tripRow('trip-1')],
      'trip_rest_stops': [
        {'name': 'النبك', 'duration_minutes': 20},
        {'name': 'حمص', 'duration_minutes': 15},
      ],
    });
    repository = SupabaseCustomerRepository(server.client);
  });

  Object? bodyOf(String name) => jsonDecode(server.requestTo(name).body);

  group('search', () {
    Map<String, List<String>> query() =>
        server.requestTo('public_trips').url.queryParametersAll;

    test('an open search sends no filters', () async {
      await repository.searchTrips((
        origin: null,
        destination: null,
        day: null,
        companyId: null,
      ));
      expect(
        query().keys.toSet().difference({'select', 'order', 'offset', 'limit'}),
        isEmpty,
      );
      expect(query()['order'], [
        'departure_time.asc.nullslast,id.asc.nullslast',
      ]);
    });

    test('each filter narrows its own column', () async {
      await repository.searchTrips((
        origin: 'دمشق',
        destination: 'حلب',
        day: null,
        companyId: 'company-1',
      ));
      expect(query()['origin_city'], ['eq.دمشق']);
      expect(query()['destination_city'], ['eq.حلب']);
      expect(query()['company_id'], ['eq.company-1']);
      expect(query(), isNot(contains('departure_time')));
    });

    test('a day is the Syrian day, across the end of a year', () async {
      await repository.searchTrips((
        origin: null,
        destination: null,
        // The time of day must not move the range.
        day: DateTime(2026, 12, 31, 23, 45),
        companyId: null,
      ));
      expect(query()['departure_time'], [
        'gte.2026-12-30T21:00:00.000Z',
        'lt.2026-12-31T21:00:00.000Z',
      ]);
    });
  });

  test('a trip on offer is read in Syrian time, as scheduled', () async {
    final found = await repository.searchTrips((
      origin: null,
      destination: null,
      day: null,
      companyId: null,
    ));
    final trip = found.single;
    expect(trip.id, 'trip-1');
    expect(trip.trip.reference, '#TRP-12');
    expect(trip.trip.departureAt, DateTime(2026, 12, 26, 0, 30));
    expect(trip.arrivalAt, DateTime(2026, 12, 26, 5));
    expect(trip.trip.status, TripStatus.scheduled);
    expect(trip.companyId, 'company-1');
    expect(trip.companyName, 'شركة الشام');
    expect(trip.companyPhone, isNull);
    expect(trip.busName, 'بولمان');
    expect(trip.busPlate, '204-د');
    expect(trip.priceSyp, 150000);
    expect(trip.seats.taken, {'2', '5'});
    expect(trip.seats.freeCount, 6);
    final columns = server
        .requestTo('public_trips')
        .url
        .queryParameters['select']!
        .split(',');
    expect(columns, containsAll(['bus_plate', 'reserved_seats']));
    // The view has no such columns, so asking for them would fail.
    expect(columns, isNot(contains('status')));
    expect(columns, isNot(contains('company_phone')));
  });

  test('a trip comes with its rest stops in travel order', () async {
    final details = (await repository.loadTrip('trip-1'))!;
    expect(details.trip.id, 'trip-1');
    expect(details.restStops.map((it) => it.name), ['النبك', 'حمص']);
    expect(details.restStops.first.duration, const Duration(minutes: 20));
    expect(
      server.requestTo('public_trips').url.queryParameters['id'],
      'eq.trip-1',
    );
    final stops = server.requestTo('trip_rest_stops').url.queryParameters;
    expect(stops['trip_id'], 'eq.trip-1');
    expect(stops['order'], startsWith('position.asc'));
  });

  test('a trip no longer on offer gives null', () async {
    server.answers['public_trips'] = <Object>[];
    expect(await repository.loadTrip('trip-1'), isNull);
  });

  test('bookings are joined with their booked trips', () async {
    server.answers['bookings'] = [
      bookingRow(
        'b-2',
        'trip-2',
        status: 'confirmed',
        payments: [
          payment('second', 'paid', '2026-12-24T08:05:00+00:00'),
          payment('first', 'failed', '2026-12-24T08:00:00+00:00'),
        ],
      ),
      // Its trip is not in the answer yet.
      bookingRow('b-new', 'trip-9'),
      bookingRow('b-1', 'trip-1', status: 'cancelled'),
    ];
    server.answers['booked_trips'] = [
      tripRow('trip-1', extra: {'status': 'cancelled', 'company_phone': '011'}),
      tripRow('trip-2', extra: {'status': 'completed', 'company_phone': null}),
    ];
    final bookings = await repository.loadBookings();
    expect(bookings.map((it) => it.id), ['b-2', 'b-1']);

    final [paid, cancelled] = bookings;
    expect(paid.trip.id, 'trip-2');
    expect(paid.booking.trip.id, 'trip-2');
    expect(paid.trip.trip.status, TripStatus.completed);
    expect(paid.trip.companyPhone, isNull);
    expect(paid.booking.payments.map((it) => it.id), ['first', 'second']);
    expect(paid.booking.isPaid, isTrue);
    expect(cancelled.trip.trip.status, TripStatus.cancelled);
    expect(cancelled.booking.trip.status, TripStatus.cancelled);
    expect(cancelled.booking.status, BookingStatus.cancelled);
    expect(cancelled.trip.companyPhone, '011');

    expect(
      server.requestTo('bookings').url.queryParameters['select'],
      startsWith('trip_id,'),
    );
    final columns = server
        .requestTo('booked_trips')
        .url
        .queryParameters['select']!
        .split(',');
    expect(columns, containsAll(['status', 'company_phone']));
  });

  test('a booking is made for electronic payment', () async {
    server.answers['create_booking'] = 'booking-1';
    final id = await repository.createBooking('trip-1', const [
      PassengerDraft(
        name: ' طارق ',
        phone: ' 0933 ',
        nationalId: ' 0101 ',
        seatNumber: '4',
      ),
      PassengerDraft(
        name: 'رنا',
        phone: '0934',
        nationalId: '0102',
        seatNumber: null,
      ),
    ]);
    expect(id, 'booking-1');
    expect(bodyOf('create_booking'), {
      'p_trip_id': 'trip-1',
      'p_payment_method': 'electronic',
      'p_passengers': [
        {
          'full_name': 'طارق',
          'phone': '0933',
          'national_id': '0101',
          'seat_number': '4',
        },
        {
          'full_name': 'رنا',
          'phone': '0934',
          'national_id': '0102',
          'seat_number': null,
        },
      ],
    });
  });

  test('changes are sent to the database functions', () async {
    server.answers.addAll({
      'pay_booking': null,
      'change_seat': null,
      'request_booking_cancellation': null,
    });
    await repository.payBooking('b', succeeds: true);
    expect(bodyOf('pay_booking'), {'p_booking_id': 'b', 'p_succeeds': true});
    await repository.payBooking('b', succeeds: false);
    expect(bodyOf('pay_booking'), {'p_booking_id': 'b', 'p_succeeds': false});
    await repository.changeSeat('p', '5');
    expect(bodyOf('change_seat'), {
      'p_passenger_id': 'p',
      'p_seat_number': '5',
    });
    await repository.requestCancellation('b');
    expect(bodyOf('request_booking_cancellation'), {'p_booking_id': 'b'});
  });

  test('refusals are translated, other failures are not', () async {
    // What the database raises to a customer, by the call that meets it.
    final create = (
      'create_booking',
      () => repository.createBooking('t', const []),
    );
    final pay = (
      'pay_booking',
      () => repository.payBooking('b', succeeds: true),
    );
    final seat = ('change_seat', () => repository.changeSeat('p', '5'));
    final cancel = (
      'request_booking_cancellation',
      () => repository.requestCancellation('b'),
    );
    for (final ((function, call), code, message, refusal) in [
      (create, 'P0001', 'not_allowed', BookingRefusal.notAllowed),
      (create, 'P0001', 'trip_unavailable', BookingRefusal.tripUnavailable),
      (create, 'P0001', 'bookings_stopped', BookingRefusal.bookingsStopped),
      (create, 'P0001', 'no_seats_left', BookingRefusal.noSeatsLeft),
      (create, 'P0001', 'seat_taken', BookingRefusal.seatTaken),
      (create, 'P0001', 'seat_unknown', BookingRefusal.seatTaken),
      (create, '23505', 'duplicate key', BookingRefusal.seatTaken),
      (create, '42501', 'permission denied', BookingRefusal.notAllowed),
      (pay, 'P0001', 'booking_not_found', BookingRefusal.notAllowed),
      (pay, 'P0001', 'booking_not_pending', BookingRefusal.bookingChanged),
      (pay, 'P0001', 'already_paid', BookingRefusal.bookingChanged),
      (pay, 'P0001', 'trip_unavailable', BookingRefusal.tripUnavailable),
      (seat, 'P0001', 'booking_closed', BookingRefusal.bookingChanged),
      (seat, 'P0001', 'already_boarded', BookingRefusal.alreadyBoarded),
      (cancel, 'P0001', 'booking_closed', BookingRefusal.bookingChanged),
    ]) {
      server.answers[function] = FakeSupabase.error(400, {
        'code': code,
        'message': message,
      });
      await expectLater(
        call(),
        throwsA(
          isA<BookingRefusedException>().having(
            (error) => error.refusal,
            '$function $message',
            refusal,
          ),
        ),
      );
    }
    for (final (function, call) in [create, pay, seat, cancel]) {
      server.answers[function] = FakeSupabase.error(500, {
        'code': 'XX000',
        'message': 'internal',
      });
      await expectLater(call(), throwsA(isA<PostgrestException>()));
    }
  });

  test('a customer signs in without a company, staff do not', () async {
    Future<AdminSession> signInAs(String role) => SupabaseAuthRepository(
      FakeSupabase({
        'token': FakeSupabase.token,
        'profiles': [
          {
            'full_name': 'رامي',
            'role': role,
            'is_active': true,
            'company': null,
          },
        ],
      }).client,
      roles: const {AdminRole.customer},
    ).signIn(email: 'a@example.com', password: 'secret');

    final session = await signInAs('customer');
    expect(session.role, AdminRole.customer);
    expect(session.userName, 'رامي');
    for (final role in [
      'employee',
      'company_admin',
      'assistant',
      'super_admin',
    ]) {
      await expectLater(
        signInAs(role),
        throwsA(
          isA<SignInException>().having(
            (error) => error.failure,
            role,
            SignInFailure.wrongApplication,
          ),
        ),
      );
    }
  });

  group('rules', () {
    final now = DateTime(2026, 12, 27, 12);

    CustomerBooking booking({
      String id = 'b',
      BookingStatus status = BookingStatus.pending,
      BookingSource source = BookingSource.customer,
      TripStatus tripStatus = TripStatus.scheduled,
      DateTime? departureAt,
      PaymentStatus? payment,
      DateTime? cancellationRequestedAt,
    }) {
      final departs = departureAt ?? DateTime(2026, 12, 28, 8);
      final trip = BookingTrip(
        id: 't-$id',
        reference: '#TRP-1',
        origin: 'دمشق',
        destination: 'حلب',
        departureAt: departs,
        status: tripStatus,
      );
      return CustomerBooking(
        booking: Booking(
          id: id,
          reference: '#BRQ-1',
          source: source,
          status: status,
          trip: trip,
          passengers: const [],
          totalSyp: 1,
          payments: [
            if (payment != null)
              Payment(
                id: 'pay',
                method: PaymentMethod.electronic,
                amountSyp: 1,
                status: payment,
                createdAt: now,
                updatedAt: now,
              ),
          ],
          rejectionReason: null,
          cancellationRequestedAt: cancellationRequestedAt,
          ticketToken: 'q',
          createdAt: now,
        ),
        trip: CustomerTrip(
          trip: trip,
          companyId: 'c',
          companyName: 'c',
          busName: 'b',
          busPlate: 'p',
          arrivalAt: departs.add(const Duration(hours: 4)),
          priceSyp: 1,
          seats: TripSeats(layout: layout, taken: const {}),
        ),
      );
    }

    test('upcoming means the customer still has to travel', () {
      expect(booking().isUpcoming(now), isTrue);
      expect(booking(status: BookingStatus.confirmed).isUpcoming(now), isTrue);
      // Left but not started, and not due to arrive yet.
      expect(
        booking(departureAt: DateTime(2026, 12, 27, 10)).isUpcoming(now),
        isTrue,
      );
      // Never started, and should have arrived.
      expect(
        booking(departureAt: DateTime(2026, 12, 27, 7)).isUpcoming(now),
        isFalse,
      );
      // A late trip under way still counts.
      expect(
        booking(
          tripStatus: TripStatus.ongoing,
          departureAt: DateTime(2026, 12, 27, 7),
        ).isUpcoming(now),
        isTrue,
      );
      for (final status in [BookingStatus.rejected, BookingStatus.cancelled]) {
        expect(booking(status: status).isUpcoming(now), isFalse);
      }
      for (final status in [TripStatus.completed, TripStatus.cancelled]) {
        expect(booking(tripStatus: status).isUpcoming(now), isFalse);
      }
    });

    test('only an unpaid own booking before the trip can be paid', () {
      expect(booking().canBePaid, isTrue);
      expect(booking(payment: PaymentStatus.failed).canBePaid, isTrue);
      expect(booking(payment: PaymentStatus.paid).canBePaid, isFalse);
      expect(booking(source: BookingSource.office).canBePaid, isFalse);
      for (final status in BookingStatus.values) {
        if (status == BookingStatus.pending) continue;
        expect(booking(status: status).canBePaid, isFalse, reason: status.name);
      }
      expect(booking(tripStatus: TripStatus.ongoing).canBePaid, isFalse);
      expect(booking(payment: PaymentStatus.paid).awaitsReview, isTrue);
      expect(booking().awaitsReview, isFalse);
    });

    test('seats change only before the departure', () {
      expect(booking().canChangeSeats(now), isTrue);
      expect(
        booking(status: BookingStatus.confirmed).canChangeSeats(now),
        isTrue,
      );
      // The database refuses from the departure time on.
      expect(booking(departureAt: now).canChangeSeats(now), isFalse);
      expect(
        booking(departureAt: DateTime(2026, 12, 27, 10)).canChangeSeats(now),
        isFalse,
      );
      expect(
        booking(status: BookingStatus.cancelled).canChangeSeats(now),
        isFalse,
      );
      expect(
        booking(tripStatus: TripStatus.ongoing).canChangeSeats(now),
        isFalse,
      );
    });

    test('a cancellation is asked for once, before the trip', () {
      expect(booking().canRequestCancellation, isTrue);
      expect(
        booking(status: BookingStatus.confirmed).canRequestCancellation,
        isTrue,
      );
      expect(
        booking(cancellationRequestedAt: now).canRequestCancellation,
        isFalse,
      );
      expect(
        booking(status: BookingStatus.rejected).canRequestCancellation,
        isFalse,
      );
      for (final status in [
        TripStatus.ongoing,
        TripStatus.completed,
        TripStatus.cancelled,
      ]) {
        expect(booking(tripStatus: status).canRequestCancellation, isFalse);
      }
    });

    test('coming bookings go soonest first, past ones latest first', () {
      final bookings = [
        booking(id: 'later', departureAt: DateTime(2026, 12, 30)),
        booking(id: 'old', departureAt: DateTime(2026, 12, 1)),
        booking(id: 'soon', departureAt: DateTime(2026, 12, 28)),
        booking(
          id: 'dropped',
          status: BookingStatus.cancelled,
          departureAt: DateTime(2026, 12, 29),
        ),
        booking(id: 'recent', departureAt: DateTime(2026, 12, 20)),
      ];
      expect(upcomingBookings(bookings, now).map((it) => it.id), [
        'soon',
        'later',
      ]);
      expect(pastBookings(bookings, now).map((it) => it.id), [
        'dropped',
        'recent',
        'old',
      ]);
    });
  });
}
