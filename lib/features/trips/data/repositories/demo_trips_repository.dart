import '../../domain/entities/trip.dart';
import '../../domain/entities/trip_draft.dart';
import '../../domain/entities/trips_overview.dart';
import '../../domain/repositories/trips_repository.dart';

/// Keeps sample trips in memory until the Supabase implementation replaces it.
class DemoTripsRepository implements TripsRepository {
  DemoTripsRepository({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  late final List<Trip> _trips = _sampleTrips(_clock());

  // The sample company runs more trips today than the table lists.
  static const _unlistedScheduled = 38;
  static const _unlistedEnRoute = 13;

  static const _cities = [
    'دمشق',
    'حلب',
    'حمص',
    'حماة',
    'اللاذقية',
    'طرطوس',
    'إدلب',
  ];

  static const _buses = [
    TripBus(id: 'bus-1', plate: '204-د', model: 'بولمان VIP', seatCount: 44),
    TripBus(id: 'bus-2', plate: '118-ح', model: 'بولمان مكيف', seatCount: 44),
    TripBus(id: 'bus-3', plate: '402-د', model: 'بولمان VIP', seatCount: 44),
    TripBus(
      id: 'bus-4',
      plate: '308-ح',
      model: 'ميكروباص سياحي',
      seatCount: 30,
    ),
    TripBus(id: 'bus-5', plate: '512-ح', model: 'بولمان مكيف', seatCount: 44),
    TripBus(id: 'bus-6', plate: '210-د', model: 'بولمان VIP', seatCount: 44),
  ];

  static const _drivers = [
    TripStaff(id: 'driver-1', name: 'خالد المحمد'),
    TripStaff(id: 'driver-2', name: 'ماهر الصباغ'),
    TripStaff(id: 'driver-3', name: 'باسل ديب'),
    TripStaff(id: 'driver-4', name: 'عماد الدين حسن'),
    TripStaff(id: 'driver-5', name: 'ياسر قاسم'),
    TripStaff(id: 'driver-6', name: 'أحمد العبدالله'),
  ];

  static const _assistants = [
    TripStaff(id: 'assistant-1', name: 'سامر حداد'),
    TripStaff(id: 'assistant-2', name: 'رامي الأحمد'),
    TripStaff(id: 'assistant-3', name: 'نور الدين شامي'),
    TripStaff(id: 'assistant-4', name: 'وائل درويش'),
    TripStaff(id: 'assistant-5', name: 'حسام خليل'),
  ];

  static const _routes = [
    TripRoute(
      origin: 'دمشق',
      destination: 'حلب',
      distanceKm: 355,
      duration: Duration(hours: 4, minutes: 30),
      tripsPerDay: 8,
      priceSyp: 150000,
    ),
    TripRoute(
      origin: 'دمشق',
      destination: 'اللاذقية',
      distanceKm: 330,
      duration: Duration(hours: 4, minutes: 15),
      tripsPerDay: 6,
      priceSyp: 140000,
    ),
    TripRoute(
      origin: 'حمص',
      destination: 'طرطوس',
      distanceKm: 95,
      duration: Duration(hours: 1, minutes: 30),
      tripsPerDay: 5,
      priceSyp: 65000,
    ),
    TripRoute(
      origin: 'حماة',
      destination: 'إدلب',
      distanceKm: 115,
      duration: Duration(hours: 1, minutes: 45),
      tripsPerDay: 4,
      priceSyp: 85000,
    ),
  ];

  static const _otherDistancesKm = {
    ('حمص', 'اللاذقية'): 185,
    ('دمشق', 'طرطوس'): 260,
    ('حلب', 'حماة'): 145,
  };

  @override
  Future<TripsOverview> loadTrips() async {
    final now = _clock();
    final today = _trips.where((trip) => trip.departsOn(now));
    int count(TripStatus status) =>
        today.where((trip) => trip.status == status).length;

    return TripsOverview(
      generatedAt: now,
      isDemo: true,
      summary: TripsSummary(
        scheduledToday:
            _unlistedScheduled + today.length - count(TripStatus.cancelled),
        enRoute: _unlistedEnRoute + count(TripStatus.ongoing),
        activeRoutes: 8,
        occupancyPercent: 84,
      ),
      trips: List.unmodifiable(_trips),
      routes: _routes,
      cities: _cities,
      buses: _buses,
      drivers: _drivers,
      assistants: _assistants,
    );
  }

  @override
  Future<Trip> scheduleTrip(TripDraft draft) async {
    final lastNumber = _trips
        .map((trip) => int.parse(trip.reference.split('-').last))
        .reduce((a, b) => a > b ? a : b);
    final trip = _build(
      draft,
      reference: '#TRP-${lastNumber + 1}',
      bookedSeats: 0,
      status: TripStatus.scheduled,
    );
    _trips.insert(0, trip);
    return trip;
  }

  @override
  Future<Trip> updateTrip(String reference, TripDraft draft) async =>
      _replace(reference, draft: draft);

  @override
  Future<void> cancelTrip(String reference) async =>
      _replace(reference, status: TripStatus.cancelled);

  Trip _replace(String reference, {TripDraft? draft, TripStatus? status}) {
    final index = _trips.indexWhere((trip) => trip.reference == reference);
    if (index < 0) throw StateError('Unknown trip $reference');
    final trip = _trips[index];
    return _trips[index] = _build(
      draft ?? TripDraft.fromTrip(trip),
      reference: reference,
      bookedSeats: trip.bookedSeats,
      status: status ?? trip.status,
    );
  }

  static Trip _build(
    TripDraft draft, {
    required String reference,
    required int bookedSeats,
    required TripStatus status,
  }) => Trip(
    reference: reference,
    origin: draft.origin,
    destination: draft.destination,
    distanceKm: _distanceKm(draft.origin, draft.destination),
    departureAt: draft.departureAt,
    arrivalAt: draft.arrivalAt,
    bus: draft.bus,
    driver: draft.driver,
    assistant: draft.assistant,
    bookedSeats: bookedSeats,
    priceSyp: draft.priceSyp,
    restStops: List.unmodifiable(draft.restStops),
    status: status,
  );

  static int? _distanceKm(String from, String to) {
    for (final route in _routes) {
      if (route.connects(from, to)) return route.distanceKm;
    }
    return _otherDistancesKm[(from, to)] ?? _otherDistancesKm[(to, from)];
  }

  static List<Trip> _sampleTrips(DateTime now) {
    DateTime at(int hour, [int minute = 0]) =>
        DateTime(now.year, now.month, now.day, hour, minute);

    return [
      _build(
        TripDraft(
          origin: 'دمشق',
          destination: 'حلب',
          departureAt: at(14, 30),
          arrivalAt: at(19),
          bus: _buses[0],
          driver: _drivers[0],
          assistant: _assistants[0],
          priceSyp: 150000,
          restStops: const [
            RestStop(name: 'استراحة النبك', duration: Duration(minutes: 20)),
          ],
        ),
        reference: '#TRP-401',
        bookedSeats: 38,
        status: TripStatus.scheduled,
      ),
      _build(
        TripDraft(
          origin: 'حمص',
          destination: 'اللاذقية',
          departureAt: at(15, 15),
          arrivalAt: at(17, 45),
          bus: _buses[1],
          driver: _drivers[1],
          assistant: _assistants[1],
          priceSyp: 110000,
        ),
        reference: '#TRP-402',
        bookedSeats: 30,
        status: TripStatus.scheduled,
      ),
      _build(
        TripDraft(
          origin: 'دمشق',
          destination: 'طرطوس',
          departureAt: at(12),
          arrivalAt: at(15, 30),
          bus: _buses[2],
          driver: _drivers[2],
          assistant: _assistants[2],
          priceSyp: 125000,
        ),
        reference: '#TRP-398',
        bookedSeats: 42,
        status: TripStatus.ongoing,
      ),
      _build(
        TripDraft(
          origin: 'حماة',
          destination: 'إدلب',
          departureAt: at(17, 45),
          arrivalAt: at(19, 30),
          bus: _buses[3],
          driver: _drivers[3],
          assistant: _assistants[3],
          priceSyp: 85000,
        ),
        reference: '#TRP-405',
        bookedSeats: 12,
        status: TripStatus.scheduled,
      ),
      _build(
        TripDraft(
          origin: 'حلب',
          destination: 'حماة',
          departureAt: at(17),
          arrivalAt: at(19),
          bus: _buses[4],
          driver: _drivers[4],
          assistant: _assistants[4],
          priceSyp: 90000,
        ),
        reference: '#TRP-396',
        bookedSeats: 0,
        status: TripStatus.cancelled,
      ),
    ];
  }
}
