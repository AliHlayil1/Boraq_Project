import 'package:boraq_shared/core/seating/seat_layout.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking_draft.dart';
import 'package:boraq_shared/features/trips/domain/entities/trip.dart';

import '../domain/customer_repository.dart';
import '../domain/customer_trip.dart';

/// Sample trips and bookings, kept in memory.
class DemoCustomerRepository implements CustomerRepository {
  DemoCustomerRepository({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    final start = _clock();
    _today = DateTime(start.year, start.month, start.day);
    _trips = {
      for (final trip in [
        _sampleTrip('t1', 401, _companies[0], 'دمشق', 'حلب', 0, 21, 5, 85000),
        _sampleTrip('t2', 402, _companies[1], 'دمشق', 'طرطوس', 0, 23, 4, 65000),
        _sampleTrip('t3', 403, _companies[0], 'دمشق', 'حلب', 1, 9, 5, 85000),
        _sampleTrip('t4', 404, _companies[1], 'دمشق', 'حلب', 1, 13, 5, 80000),
        _sampleTrip(
          't5',
          405,
          _companies[2],
          'حلب',
          'اللاذقية',
          1,
          15,
          4,
          70000,
        ),
        _sampleTrip(
          't6',
          406,
          _companies[2],
          'دمشق',
          'اللاذقية',
          2,
          8,
          5,
          75000,
        ),
        _sampleTrip(
          't7',
          390,
          _companies[1],
          'حمص',
          'دمشق',
          -12,
          10,
          3,
          45000,
          status: TripStatus.completed,
        ),
      ])
        trip.id: trip,
    };
    _bookings = {
      for (final booking in [
        _sampleBooking('b1', 8842, 't3', const ['9', '10'], isConfirmed: true),
        _sampleBooking('b2', 8901, 't6', const ['4']),
        _sampleBooking('b3', 8120, 't7', const ['2'], isConfirmed: true),
      ])
        booking.id: booking,
    };
  }

  static const _companies = [
    TravelCompany(id: 'c1', name: 'شركة الشام للنقل البري', city: 'دمشق'),
    TravelCompany(id: 'c2', name: 'شركة الساحل الذهبي', city: 'طرطوس'),
    TravelCompany(id: 'c3', name: 'شركة النجم السوري', city: 'حلب'),
  ];
  static const _stops = [
    RestStop(name: 'استراحة النبك', duration: Duration(minutes: 20)),
  ];
  static const _people = [
    ('محمد خالد العلي', '+963933412508', '01010203040'),
    ('سارة خالد العلي', '+963944881209', '01010203041'),
  ];

  final DateTime Function() _clock;
  late final DateTime _today;
  late final Map<String, CustomerTrip> _trips;
  late final Map<String, Booking> _bookings;
  var _nextNumber = 9000;

  CustomerTrip _sampleTrip(
    String id,
    int number,
    TravelCompany company,
    String origin,
    String destination,
    int inDays,
    int hour,
    int hours,
    int price, {
    TripStatus status = TripStatus.scheduled,
  }) {
    final departure = DateTime(
      _today.year,
      _today.month,
      _today.day + inDays,
      hour,
    );
    final isVip = number.isOdd;
    return CustomerTrip(
      trip: BookingTrip(
        id: id,
        reference: '#TRP-$number',
        origin: origin,
        destination: destination,
        departureAt: departure,
        status: status,
      ),
      companyId: company.id,
      companyName: company.name,
      companyPhone: '+963112223344',
      busName: isVip ? 'مرسيدس VIP' : 'حافلة بولمان',
      busPlate: '$number-د',
      arrivalAt: departure.add(Duration(hours: hours)),
      priceSyp: price,
      seats: TripSeats(
        layout: SeatLayout.fromTemplate(
          isVip ? SeatTemplate.twoOne : SeatTemplate.twoTwo,
          rows: 9,
        ),
        taken: const {'1', '2', '7', '8', '15'},
      ),
    );
  }

  Booking _sampleBooking(
    String id,
    int number,
    String tripId,
    List<String> seats, {
    bool isConfirmed = false,
  }) {
    final trip = _trips[tripId]!;
    final madeAt = trip.trip.departureAt.subtract(const Duration(days: 5));
    return _booking(
      id: id,
      number: number,
      trip: trip.trip,
      status: isConfirmed ? BookingStatus.confirmed : BookingStatus.pending,
      passengers: [
        for (final (index, seat) in seats.indexed)
          BookingPassenger(
            id: '$id-$index',
            name: _people[index].$1,
            phone: _people[index].$2,
            nationalId: _people[index].$3,
            seatNumber: seat,
            isBoarded: false,
          ),
      ],
      totalSyp: trip.priceSyp * seats.length,
      payments: [
        _payment(PaymentStatus.paid, trip.priceSyp * seats.length, madeAt),
      ],
      createdAt: madeAt,
    );
  }

  static Payment _payment(PaymentStatus status, int amount, DateTime at) =>
      Payment(
        id: 'p-${at.microsecondsSinceEpoch}',
        method: PaymentMethod.electronic,
        amountSyp: amount,
        status: status,
        createdAt: at,
        updatedAt: at,
      );

  static Booking _booking({
    required String id,
    required int number,
    required BookingTrip trip,
    required BookingStatus status,
    required List<BookingPassenger> passengers,
    required int totalSyp,
    required List<Payment> payments,
    required DateTime createdAt,
  }) => Booking(
    id: id,
    reference: '#BRQ-$number',
    source: BookingSource.customer,
    status: status,
    trip: trip,
    passengers: passengers,
    totalSyp: totalSyp,
    payments: payments,
    rejectionReason: null,
    cancellationRequestedAt: null,
    ticketToken: '4f1c2a3b-0000-4000-8000-0000$number'.padRight(36, '0'),
    createdAt: createdAt,
  );

  void _change(
    String id, {
    List<BookingPassenger>? passengers,
    List<Payment>? payments,
    DateTime? cancellationRequestedAt,
  }) {
    final old = _bookings[id]!;
    _bookings[id] = Booking(
      id: old.id,
      reference: old.reference,
      source: old.source,
      status: old.status,
      trip: old.trip,
      passengers: passengers ?? old.passengers,
      totalSyp: old.totalSyp,
      payments: payments ?? old.payments,
      rejectionReason: old.rejectionReason,
      cancellationRequestedAt:
          cancellationRequestedAt ?? old.cancellationRequestedAt,
      ticketToken: old.ticketToken,
      createdAt: old.createdAt,
    );
  }

  /// The trip with the seats its bookings hold now.
  CustomerTrip _current(String id) {
    final trip = _trips[id]!;
    return CustomerTrip(
      trip: trip.trip,
      companyId: trip.companyId,
      companyName: trip.companyName,
      companyPhone: trip.companyPhone,
      busName: trip.busName,
      busPlate: trip.busPlate,
      arrivalAt: trip.arrivalAt,
      priceSyp: trip.priceSyp,
      seats: TripSeats(
        layout: trip.seats.layout,
        taken: {
          ...trip.seats.taken,
          for (final booking in _bookings.values)
            if (booking.trip.id == id)
              for (final passenger in booking.passengers) ?passenger.seatNumber,
        },
      ),
    );
  }

  Iterable<CustomerTrip> get _offered => _trips.values
      .where(
        (trip) =>
            trip.trip.status == TripStatus.scheduled &&
            trip.trip.departureAt.isAfter(_clock()),
      )
      .map((trip) => _current(trip.id));

  @override
  Future<List<TravelCompany>> loadCompanies() async => _companies;

  @override
  Future<List<CustomerTrip>> searchTrips(TripSearch search) async =>
      _offered.where((trip) {
          final departure = trip.trip.departureAt;
          final day = search.day;
          return (search.origin ?? trip.trip.origin) == trip.trip.origin &&
              (search.destination ?? trip.trip.destination) ==
                  trip.trip.destination &&
              (search.companyId ?? trip.companyId) == trip.companyId &&
              (day == null ||
                  DateTime(day.year, day.month, day.day) ==
                      DateTime(departure.year, departure.month, departure.day));
        }).toList()
        ..sort((a, b) => a.trip.departureAt.compareTo(b.trip.departureAt));

  @override
  Future<TripDetails?> loadTrip(String tripId) async {
    final trip = _offered.where((trip) => trip.id == tripId).firstOrNull;
    return trip == null ? null : TripDetails(trip: trip, restStops: _stops);
  }

  @override
  Future<List<CustomerBooking>> loadBookings() async => [
    for (final booking in _bookings.values)
      CustomerBooking(booking: booking, trip: _current(booking.trip.id)),
  ];

  @override
  Future<List<RestStop>> loadRestStops(String tripId) async => _stops;

  @override
  Future<String> createBooking(
    String tripId,
    List<PassengerDraft> passengers,
  ) async {
    final trip = (await loadTrip(tripId))?.trip;
    if (trip == null) {
      throw const BookingRefusedException(BookingRefusal.tripUnavailable);
    }
    final used = {...trip.seats.taken};
    final chosen = [for (final passenger in passengers) ?passenger.seatNumber];
    if (chosen.any(used.contains)) {
      throw const BookingRefusedException(BookingRefusal.seatTaken);
    }
    used.addAll(chosen);
    final free = [
      for (final seat in trip.seats.layout.seats)
        if (!used.contains(seat.number)) seat.number,
    ];
    if (free.length < passengers.length - chosen.length) {
      throw const BookingRefusedException(BookingRefusal.noSeatsLeft);
    }
    final number = _nextNumber++;
    final id = 'b$number';
    final now = _clock();
    final total = trip.priceSyp * passengers.length;
    _bookings[id] = _booking(
      id: id,
      number: number,
      trip: trip.trip,
      status: BookingStatus.pending,
      passengers: [
        for (final (index, passenger) in passengers.indexed)
          BookingPassenger(
            id: '$id-$index',
            name: passenger.name.trim(),
            phone: passenger.phone.trim(),
            nationalId: passenger.nationalId.trim(),
            seatNumber: passenger.seatNumber ?? free.removeAt(0),
            isBoarded: false,
          ),
      ],
      totalSyp: total,
      payments: [_payment(PaymentStatus.pending, total, now)],
      createdAt: now,
    );
    return id;
  }

  @override
  Future<void> payBooking(String bookingId, {required bool succeeds}) async {
    final booking = _bookings[bookingId]!;
    if (booking.isPaid) {
      throw const BookingRefusedException(BookingRefusal.bookingChanged);
    }
    _change(
      bookingId,
      payments: [
        _payment(
          succeeds ? PaymentStatus.paid : PaymentStatus.failed,
          booking.totalSyp,
          _clock(),
        ),
      ],
    );
  }

  @override
  Future<void> changeSeat(String passengerId, String seatNumber) async {
    final booking = _bookings.values.firstWhere(
      (booking) => booking.passengers.any((it) => it.id == passengerId),
    );
    if (_current(booking.trip.id).seats.taken.contains(seatNumber)) {
      throw const BookingRefusedException(BookingRefusal.seatTaken);
    }
    _change(
      booking.id,
      passengers: [
        for (final passenger in booking.passengers)
          if (passenger.id == passengerId)
            BookingPassenger(
              id: passenger.id,
              name: passenger.name,
              phone: passenger.phone,
              nationalId: passenger.nationalId,
              seatNumber: seatNumber,
              isBoarded: passenger.isBoarded,
            )
          else
            passenger,
      ],
    );
  }

  @override
  Future<void> requestCancellation(String bookingId) async =>
      _change(bookingId, cancellationRequestedAt: _clock());
}
