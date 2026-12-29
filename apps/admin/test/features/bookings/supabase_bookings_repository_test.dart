import 'dart:convert';

import 'package:boraq_shared/core/seating/seat_layout.dart';
import 'package:boraq_shared/core/time/boraq_period.dart';
import 'package:boraq_project/features/bookings/data/repositories/supabase_bookings_repository.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking_draft.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'package:boraq_test_support/fake_supabase.dart';

void main() {
  const trip = {
    'id': 'trip-1',
    'number': 12,
    'origin_city': 'دمشق',
    'destination_city': 'حلب',
    'departure_time': '2026-12-27T09:00:00+00:00',
    'status': 'scheduled',
  };
  Map<String, Object?> passenger(String id, String? seat) => {
    'id': id,
    'full_name': 'مسافر $id',
    'phone': '0933',
    'national_id': '0101',
    'seat_number': seat,
    'is_boarded': false,
  };
  Map<String, Object?> payment(String id, String status, String time) => {
    'id': id,
    'method': 'electronic',
    'amount': 300000.0,
    'status': status,
    'created_at': time,
    'updated_at': time,
  };

  SupabaseBookingsRepository repositoryOf(FakeSupabase server) =>
      SupabaseBookingsRepository(
        server.client,
        now: () => DateTime(2026, 12, 26, 14),
      );

  test('bookings are read with passengers, payments and trip', () async {
    final server = FakeSupabase({
      'bookings': [
        {
          'id': 'booking-1',
          'number': 7,
          'source': 'customer',
          'status': 'pending',
          'total_amount': 300000.0,
          'rejection_reason': null,
          'cancellation_requested_at': null,
          'qr_token': 'token-1',
          'created_at': '2026-12-26T08:00:00+00:00',
          'trip': trip,
          'passengers': [passenger('a', '10'), passenger('b', '2')],
          'payments': [
            payment('second', 'paid', '2026-12-26T08:05:00+00:00'),
            payment('first', 'failed', '2026-12-26T08:00:00+00:00'),
          ],
        },
      ],
    });
    final overview = await repositoryOf(server)
        .loadBookings(BoraqPeriod.last7Days);
    final booking = overview.bookings.single;
    expect(booking.reference, '#BRQ-7');
    expect(booking.trip.departureAt, DateTime(2026, 12, 27, 12));
    expect(booking.passengers.map((it) => it.seatNumber), ['2', '10']);
    expect(booking.lastPayment?.id, 'second');
    expect(booking.canBeConfirmed, isTrue);

    // Seven Syrian days, and whatever is still open.
    final filter = server.requestTo('bookings').url.queryParameters['or']!;
    expect(filter, contains('created_at.gte.2026-12-19T21:00:00.000Z'));
    expect(filter, contains('created_at.lt.2026-12-26T21:00:00.000Z'));
    expect(filter, contains('status.eq.pending'));
    expect(filter, contains('cancellation_requested_at.not.is.null'));
  });

  test('sold seats are read from the passengers of the trip', () async {
    final layout = SeatLayout.fromTemplate(SeatTemplate.twoTwo, rows: 2);
    final server = FakeSupabase({
      'trips': {'seat_layout': layout.toJson()},
      'passengers': [
        {'seat_number': '3'},
      ],
    });
    final seats = await repositoryOf(server).loadSeats('trip-1');
    expect(seats.taken, {'3'});
    expect(seats.freeCount, 7);
    final query = server.requestTo('passengers').url.queryParameters;
    expect(query['trip_id'], 'eq.trip-1');
    expect(query['seat_number'], 'not.is.null');
  });

  test('an office booking sends its passengers and chosen seats', () async {
    final server = FakeSupabase({
      'trips': [
        {...trip, 'price_syp': 150000.0},
      ],
      'create_booking': 'booking-1',
    });
    final repository = repositoryOf(server);
    final bookable = (await repository.loadBookableTrips()).single;
    expect(bookable.priceSyp, 150000);
    await repository.createBooking(
      BookingDraft(
        trip: bookable,
        method: PaymentMethod.cash,
        passengers: const [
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
        ],
      ),
    );
    expect(jsonDecode(server.requestTo('create_booking').body), {
      'p_trip_id': 'trip-1',
      'p_payment_method': 'cash',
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

  test('each decision calls its database function', () async {
    final server = FakeSupabase({});
    final repository = repositoryOf(server);
    await repository.confirmBooking('b');
    await repository.rejectBooking('b', 'سبب');
    await repository.resolveCancellation('b', approve: true);
    await repository.payBooking('b', succeeds: false);
    await repository.changeSeat('p', '5');
    expect(
      [
        for (final request in server.requests)
          {request.url.pathSegments.last: jsonDecode(request.body)},
      ],
      [
        {
          'confirm_booking': {'p_booking_id': 'b'},
        },
        {
          'reject_booking': {'p_booking_id': 'b', 'p_reason': 'سبب'},
        },
        {
          'resolve_booking_cancellation': {
            'p_booking_id': 'b',
            'p_approve': true,
          },
        },
        {
          'pay_booking': {'p_booking_id': 'b', 'p_succeeds': false},
        },
        {
          'change_seat': {'p_passenger_id': 'p', 'p_seat_number': '5'},
        },
      ],
    );
  });

  test('refusals are translated, other failures are not', () async {
    final server = FakeSupabase({});
    final repository = repositoryOf(server);
    for (final (code, message, refusal) in [
      ('P0001', 'bookings_stopped', BookingRefusal.bookingsStopped),
      ('P0001', 'seat_taken', BookingRefusal.seatTaken),
      ('23505', 'duplicate key', BookingRefusal.seatTaken),
      ('P0001', 'no_seats_left', BookingRefusal.noSeatsLeft),
      ('P0001', 'trip_unavailable', BookingRefusal.tripUnavailable),
      ('P0001', 'booking_not_pending', BookingRefusal.bookingChanged),
      ('P0001', 'booking_not_found', BookingRefusal.notAllowed),
      ('42501', 'permission denied', BookingRefusal.notAllowed),
    ]) {
      server.answers['confirm_booking'] = FakeSupabase.error(400, {
        'code': code,
        'message': message,
      });
      await expectLater(
        repository.confirmBooking('b'),
        throwsA(
          isA<BookingRefusedException>().having(
            (error) => error.refusal,
            message,
            refusal,
          ),
        ),
      );
    }
    server.answers['confirm_booking'] = FakeSupabase.error(500, {
      'code': 'XX000',
      'message': 'internal',
    });
    await expectLater(
      repository.confirmBooking('b'),
      throwsA(isA<PostgrestException>()),
    );
  });
}
