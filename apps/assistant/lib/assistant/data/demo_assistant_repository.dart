import 'package:boraq_shared/features/trips/domain/entities/trip.dart';

import '../domain/assigned_trip.dart';
import '../domain/assistant_repository.dart';

/// Sample trips kept in memory, for the demo app and tests.
class DemoAssistantRepository implements AssistantRepository {
  DemoAssistantRepository({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    final now = _clock();
    DateTime at(int hour, [int minute = 0, int days = 0]) =>
        DateTime(now.year, now.month, now.day + days, hour, minute);
    const driver = (name: 'أحمد المنصور', phone: '+963944128390');
    _trips = [
      AssignedTrip(
        id: 'trip-1',
        reference: '#TRP-401',
        origin: 'دمشق',
        destination: 'حلب',
        departureAt: at(14, 30),
        arrivalAt: at(18, 45),
        status: TripStatus.scheduled,
        busName: 'بولمان VIP',
        busPlate: '204-د',
        driver: driver,
        restStops: const [
          RestStop(name: 'استراحة النبك', duration: Duration(minutes: 20)),
          RestStop(name: 'استراحة حمص', duration: Duration(minutes: 15)),
        ],
      ),
      AssignedTrip(
        id: 'trip-2',
        reference: '#TRP-408',
        origin: 'حلب',
        destination: 'دمشق',
        departureAt: at(20, 30),
        arrivalAt: at(23, 50),
        status: TripStatus.scheduled,
        busName: 'بولمان VIP',
        busPlate: '204-د',
        driver: driver,
        restStops: const [],
      ),
      AssignedTrip(
        id: 'trip-3',
        reference: '#TRP-390',
        origin: 'حمص',
        destination: 'اللاذقية',
        departureAt: at(9, 0, -1),
        arrivalAt: at(11, 30, -1),
        status: TripStatus.completed,
        busName: 'بولمان مكيف',
        busPlate: '118-ح',
        driver: (name: 'ماهر الصباغ', phone: '+963933100200'),
        restStops: const [],
        startedAt: at(9, 5, -1),
        endedAt: at(11, 40, -1),
      ),
    ];
  }

  /// Codes that work as tickets: two bookings of the first trip, and one of
  /// the second.
  static const ticket = 'ticket-1';
  static const singleTicket = 'ticket-2';
  static const otherTripTicket = 'ticket-3';

  final DateTime Function() _clock;
  late final List<AssignedTrip> _trips;

  final _bookings = <String, ScannedBooking>{
    ticket: const ScannedBooking(
      tripId: 'trip-1',
      passengers: [
        TripPassenger(
          id: 'p-1',
          name: 'سامر حداد',
          seat: '1',
          isBoarded: false,
        ),
        TripPassenger(
          id: 'p-2',
          name: 'هالة حداد',
          seat: '2',
          isBoarded: false,
        ),
      ],
    ),
    singleTicket: const ScannedBooking(
      tripId: 'trip-1',
      passengers: [
        TripPassenger(
          id: 'p-3',
          name: 'وائل درويش',
          seat: '7',
          isBoarded: true,
        ),
      ],
    ),
    'office': const ScannedBooking(
      tripId: 'trip-1',
      passengers: [
        TripPassenger(
          id: 'p-4',
          name: 'نور شامي',
          seat: '10',
          isBoarded: false,
        ),
      ],
    ),
    otherTripTicket: const ScannedBooking(
      tripId: 'trip-2',
      passengers: [
        TripPassenger(
          id: 'p-5',
          name: 'حسام خليل',
          seat: '4',
          isBoarded: false,
        ),
      ],
    ),
  };

  @override
  Future<AssignedTrips> loadTrips() async =>
      AssignedTrips(generatedAt: _clock(), isDemo: true, trips: _trips);

  @override
  Future<List<TripPassenger>> loadPassengers(String tripId) async => [
    for (final booking in _bookings.values)
      if (booking.tripId == tripId) ...booking.passengers,
  ]..sort(TripPassenger.bySeat);

  @override
  Future<void> startTrip(String tripId) async =>
      _move(tripId, from: TripStatus.scheduled, to: TripStatus.ongoing);

  @override
  Future<void> endTrip(String tripId) async =>
      _move(tripId, from: TripStatus.ongoing, to: TripStatus.completed);

  void _move(String id, {required TripStatus from, required TripStatus to}) {
    final index = _trips.indexWhere((trip) => trip.id == id);
    final trip = _trips[index];
    if (trip.status != from) {
      throw const AssistantRefusedException(AssistantRefusal.tripChanged);
    }
    final isEnding = to == TripStatus.completed;
    _trips[index] = AssignedTrip(
      id: trip.id,
      reference: trip.reference,
      origin: trip.origin,
      destination: trip.destination,
      departureAt: trip.departureAt,
      arrivalAt: trip.arrivalAt,
      status: to,
      busName: trip.busName,
      busPlate: trip.busPlate,
      driver: trip.driver,
      restStops: trip.restStops,
      startedAt: isEnding ? trip.startedAt : _clock(),
      endedAt: isEnding ? _clock() : null,
    );
  }

  @override
  Future<ScannedBooking> scanTicket(String code) async =>
      _bookings[code] ??
      (throw const AssistantRefusedException(AssistantRefusal.ticketInvalid));

  @override
  Future<void> boardPassenger(String passengerId) async {
    for (final MapEntry(key: code, value: booking) in _bookings.entries) {
      for (final passenger in booking.passengers) {
        if (passenger.id != passengerId) continue;
        if (passenger.isBoarded) {
          throw const AssistantRefusedException(
            AssistantRefusal.alreadyBoarded,
          );
        }
        _bookings[code] = ScannedBooking(
          tripId: booking.tripId,
          passengers: [
            for (final other in booking.passengers)
              other.id == passengerId ? other.boarded() : other,
          ],
        );
        return;
      }
    }
    throw const AssistantRefusedException(AssistantRefusal.ticketInvalid);
  }
}
