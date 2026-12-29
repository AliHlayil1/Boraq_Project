import 'package:boraq_shared/core/seating/seat_layout.dart';
import 'package:boraq_shared/core/time/boraq_period.dart';
import 'package:boraq_shared/features/trips/domain/entities/trip.dart'
    show TripStatus;
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking_draft.dart';

import '../../domain/repositories/bookings_repository.dart';

/// Keeps sample bookings in memory for the demo app, under the same rules as
/// the database.
class DemoBookingsRepository implements BookingsRepository {
  DemoBookingsRepository({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  late final DateTime _start = _clock();
  final _layout = SeatLayout.fromTemplate(SeatTemplate.twoTwo, rows: 11);
  var _nextNumber = 9422;

  late final List<BookableTrip> _trips = [
    _trip(401, 'دمشق', 'حلب', const Duration(hours: 3), 150000),
    _trip(402, 'حمص', 'اللاذقية', const Duration(hours: 5), 110000),
    _trip(405, 'حماة', 'إدلب', const Duration(days: 1), 85000),
  ];

  late final List<Booking> _bookings = [
    _sample(
      9421,
      _trips[0],
      ['طارق العلي', 'رنا العلي', 'كريم العلي'],
      seats: ['12', '13', '14'],
      source: BookingSource.office,
      method: PaymentMethod.cash,
      status: BookingStatus.confirmed,
    ),
    _sample(
      9420,
      _trips[1],
      ['ريم السالم'],
      seats: ['7'],
      status: BookingStatus.pending,
    ),
    _sample(
      9419,
      _trips[0],
      ['وسيم حمزة', 'هبة حمزة'],
      seats: ['18', '19'],
      status: BookingStatus.confirmed,
      cancellationRequested: true,
    ),
    _sample(
      9418,
      _trips[2],
      ['سعاد مراد'],
      seats: ['1'],
      source: BookingSource.office,
      status: BookingStatus.pending,
      payment: PaymentStatus.pending,
    ),
    _sample(
      9417,
      _trips[1],
      ['لينا الخوري', 'جورج الخوري'],
      seats: [null, null],
      status: BookingStatus.rejected,
      payment: PaymentStatus.refunded,
      rejectionReason: 'بيانات أحد المسافرين غير مكتملة',
    ),
  ];

  BookableTrip _trip(
    int number,
    String origin,
    String destination,
    Duration departsIn,
    int price,
  ) => BookableTrip(
    trip: BookingTrip(
      id: 'trip-$number',
      reference: '#TRP-$number',
      origin: origin,
      destination: destination,
      departureAt: _start.add(departsIn),
      status: TripStatus.scheduled,
    ),
    priceSyp: price,
  );

  Booking _sample(
    int number,
    BookableTrip trip,
    List<String> names, {
    required List<String?> seats,
    required BookingStatus status,
    BookingSource source = BookingSource.customer,
    PaymentMethod method = PaymentMethod.electronic,
    PaymentStatus payment = PaymentStatus.paid,
    String? rejectionReason,
    bool cancellationRequested = false,
  }) {
    final createdAt = _start.subtract(Duration(minutes: (9422 - number) * 35));
    return Booking(
      id: 'booking-$number',
      reference: '#BRQ-$number',
      source: source,
      status: status,
      trip: trip.trip,
      passengers: [
        for (final (index, name) in names.indexed)
          BookingPassenger(
            id: 'passenger-$number-$index',
            name: name,
            phone: '0933 412 ${890 + index}',
            nationalId: '0101${number}00$index',
            seatNumber: seats[index],
            isBoarded: false,
          ),
      ],
      totalSyp: trip.priceSyp * names.length,
      payments: [
        Payment(
          id: '$number-payment',
          method: method,
          amountSyp: trip.priceSyp * names.length,
          status: payment,
          createdAt: createdAt,
          updatedAt: createdAt,
        ),
      ],
      rejectionReason: rejectionReason,
      cancellationRequestedAt: cancellationRequested ? _start : null,
      ticketToken: '6f1c2d1e-0000-4000-8000-00000000$number',
      createdAt: createdAt,
    );
  }

  @override
  Future<BookingsOverview> loadBookings(BoraqPeriod period) async =>
      BookingsOverview(
        generatedAt: _clock(),
        isDemo: true,
        bookings: List.unmodifiable(_bookings),
      );

  @override
  Future<List<BookableTrip>> loadBookableTrips() async => _trips;

  @override
  Future<TripSeats> loadSeats(String tripId) async => TripSeats(
    layout: _layout,
    taken: {
      for (final booking in _bookings)
        if (booking.trip.id == tripId)
          for (final passenger in booking.passengers) ?passenger.seatNumber,
    },
  );

  @override
  Future<void> createBooking(BookingDraft draft) async {
    final taken = {...(await loadSeats(draft.trip.trip.id)).taken};
    final chosen = [
      for (final passenger in draft.passengers) ?passenger.seatNumber,
    ];
    if (chosen.any(taken.contains)) {
      throw const BookingRefusedException(BookingRefusal.seatTaken);
    }
    taken.addAll(chosen);
    final seats = <String?>[];
    for (final passenger in draft.passengers) {
      final seat =
          passenger.seatNumber ??
          _layout.seats
              .map((seat) => seat.number)
              .where((number) => !taken.contains(number))
              .firstOrNull;
      if (seat == null) {
        throw const BookingRefusedException(BookingRefusal.noSeatsLeft);
      }
      taken.add(seat);
      seats.add(seat);
    }

    final isCash = draft.method == PaymentMethod.cash;
    final number = _nextNumber++;
    final now = _clock();
    final total = draft.trip.priceSyp * draft.passengers.length;
    _bookings.insert(
      0,
      Booking(
        id: 'booking-$number',
        reference: '#BRQ-$number',
        source: BookingSource.office,
        status: isCash ? BookingStatus.confirmed : BookingStatus.pending,
        trip: draft.trip.trip,
        passengers: [
          for (final (index, passenger) in draft.passengers.indexed)
            BookingPassenger(
              id: 'passenger-$number-$index',
              name: passenger.name.trim(),
              phone: passenger.phone.trim(),
              nationalId: passenger.nationalId.trim(),
              seatNumber: seats[index],
              isBoarded: false,
            ),
        ]..sort((a, b) => compareSeats(a.seatNumber, b.seatNumber)),
        totalSyp: total,
        payments: [
          Payment(
            id: '$number-payment',
            method: draft.method,
            amountSyp: total,
            status: isCash ? PaymentStatus.paid : PaymentStatus.pending,
            createdAt: now,
            updatedAt: now,
          ),
        ],
        rejectionReason: null,
        cancellationRequestedAt: null,
        ticketToken: '6f1c2d1e-0000-4000-8000-00000000$number',
        createdAt: now,
      ),
    );
  }

  @override
  Future<void> confirmBooking(String bookingId) async =>
      _change(bookingId, status: BookingStatus.confirmed);

  @override
  Future<void> rejectBooking(String bookingId, String reason) async => _change(
    bookingId,
    status: BookingStatus.rejected,
    rejectionReason: reason,
    payment: _find(bookingId).isPaid
        ? PaymentStatus.refunded
        : PaymentStatus.failed,
    releasesSeats: true,
  );

  @override
  Future<void> resolveCancellation(
    String bookingId, {
    required bool approve,
  }) async => approve
      ? _change(
          bookingId,
          status: BookingStatus.cancelled,
          releasesSeats: true,
          endsRequest: true,
        )
      : _change(bookingId, endsRequest: true);

  @override
  Future<void> payBooking(String bookingId, {required bool succeeds}) async =>
      succeeds
      ? _change(
          bookingId,
          status: BookingStatus.confirmed,
          payment: PaymentStatus.paid,
        )
      : _change(bookingId, payment: PaymentStatus.failed);

  @override
  Future<void> changeSeat(String passengerId, String seatNumber) async {
    final booking = _bookings.firstWhere(
      (booking) => booking.passengers.any((it) => it.id == passengerId),
    );
    if ((await loadSeats(booking.trip.id)).taken.contains(seatNumber)) {
      throw const BookingRefusedException(BookingRefusal.seatTaken);
    }
    _change(booking.id, seatOf: {passengerId: seatNumber});
  }

  Booking _find(String id) =>
      _bookings.firstWhere((booking) => booking.id == id);

  void _change(
    String id, {
    BookingStatus? status,
    PaymentStatus? payment,
    String? rejectionReason,
    bool releasesSeats = false,
    bool endsRequest = false,
    Map<String, String> seatOf = const {},
  }) {
    final old = _find(id);
    _bookings[_bookings.indexOf(old)] = Booking(
      id: old.id,
      reference: old.reference,
      source: old.source,
      status: status ?? old.status,
      trip: old.trip,
      passengers: [
        for (final passenger in old.passengers)
          BookingPassenger(
            id: passenger.id,
            name: passenger.name,
            phone: passenger.phone,
            nationalId: passenger.nationalId,
            seatNumber: releasesSeats
                ? null
                : seatOf[passenger.id] ?? passenger.seatNumber,
            isBoarded: passenger.isBoarded,
          ),
      ]..sort((a, b) => compareSeats(a.seatNumber, b.seatNumber)),
      totalSyp: old.totalSyp,
      payments: [
        for (final entry in old.payments)
          Payment(
            id: entry.id,
            method: entry.method,
            amountSyp: entry.amountSyp,
            status: payment ?? entry.status,
            createdAt: entry.createdAt,
            updatedAt: payment == null ? entry.updatedAt : _clock(),
          ),
      ],
      rejectionReason: rejectionReason ?? old.rejectionReason,
      cancellationRequestedAt: endsRequest ? null : old.cancellationRequestedAt,
      ticketToken: old.ticketToken,
      createdAt: old.createdAt,
    );
  }
}
