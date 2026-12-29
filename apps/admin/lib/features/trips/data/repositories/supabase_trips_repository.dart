import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:boraq_shared/core/data/fetch_all.dart';
import 'package:boraq_shared/core/time/syria_time.dart';
import 'package:boraq_shared/features/trips/domain/entities/trip.dart';

import '../../domain/entities/trip_draft.dart';

import 'package:boraq_shared/features/trips/domain/entities/trips_overview.dart';

import '../../domain/repositories/trips_repository.dart';

typedef _Row = Map<String, dynamic>;

/// The signed-in company's trips. Which rows are visible and which changes are
/// accepted is decided by the database's access rules, not here.
class SupabaseTripsRepository implements TripsRepository {
  const SupabaseTripsRepository(this._client, {this._now = SyriaTime.now});

  final SupabaseClient _client;
  final DateTime Function() _now;

  static const _tripColumns =
      'id,number,origin_city,destination_city,departure_time,arrival_time,'
      'price_syp,status,seats:seat_layout->seats,'
      'bus:buses(id,name,plate_number),'
      'driver:drivers(id,full_name),'
      'assistant:profiles!trips_assistant_id_company_id_fkey(id,full_name),'
      'trip_rest_stops(name,duration_minutes,position),'
      'expenses(type,amount,description,recorded_on,created_at),'
      'bookings(passengers_count,status)';

  static const _refusals = {
    'not_allowed': TripRefusal.notAllowed,
    'trip_not_found': TripRefusal.notAllowed,
    'bus_unavailable': TripRefusal.busUnavailable,
    'driver_unavailable': TripRefusal.driverUnavailable,
    'assistant_unavailable': TripRefusal.assistantUnavailable,
    'departure_in_past': TripRefusal.departureInPast,
    'trip_not_scheduled': TripRefusal.tripNotScheduled,
    'trip_has_bookings': TripRefusal.tripHasBookings,
  };

  @override
  Future<TripsOverview> loadTrips({DateTime? day}) async {
    final now = _now();
    final (trips, buses, drivers, assistants) = await (
      fetchAll(() {
        final trips = _client.from('trips').select(_tripColumns);
        return (day == null
                ? trips
                : trips.or('${_departsOn(now)},${_departsOn(day)}'))
            .order('departure_time', ascending: true)
            .order('id', ascending: true);
      }),
      _client
          .from('buses')
          .select('id,name,plate_number,total_seats')
          .eq('is_active', true)
          .order('plate_number', ascending: true),
      _client
          .from('drivers')
          .select('id,full_name')
          .eq('is_active', true)
          .order('full_name', ascending: true),
      _client
          .from('profiles')
          .select('id,full_name')
          .eq('role', 'assistant')
          .eq('is_active', true)
          .order('full_name', ascending: true),
    ).wait;

    return TripsOverview(
      generatedAt: now,
      isDemo: false,
      trips: [for (final row in trips) _trip(row)],
      cities: syrianCities,
      buses: [
        for (final row in buses)
          _bus(row, seatCount: row['total_seats'] as int),
      ],
      drivers: [for (final row in drivers) _staff(row)],
      assistants: [for (final row in assistants) _staff(row)],
    );
  }

  @override
  Future<void> scheduleTrip(TripDraft draft) => _change(
    () => _client.rpc<void>(
      'create_trip',
      params: {
        ..._draftValues(draft),
        'p_bus_id': draft.bus.id,
        'p_driver_id': draft.driver.id,
      },
    ),
  );

  @override
  Future<void> updateTrip(String tripId, TripDraft draft) => _change(
    () => _client.rpc<void>(
      'update_trip',
      params: {..._draftValues(draft), 'p_trip_id': tripId},
    ),
  );

  @override
  Future<void> cancelTrip(String tripId) => _change(
    () => _client.rpc<void>('cancel_trip', params: {'p_trip_id': tripId}),
  );

  @override
  Future<void> addExpense(String tripId, TripExpense expense) => _change(
    () => _client.from('expenses').insert({
      'trip_id': tripId,
      'type': expense.type,
      'amount': expense.amountSyp,
      'description': expense.description,
      'recorded_on': expense.recordedOn.toIso8601String().substring(0, 10),
    }),
  );

  static Future<void> _change(Future<void> Function() action) async {
    try {
      await action();
    } on PostgrestException catch (error) {
      // 42501 is the access rules refusing the row.
      final refusal = error.code == '42501'
          ? TripRefusal.notAllowed
          : _refusals[error.message];
      if (refusal == null) rethrow;
      throw TripRefusedException(refusal);
    }
  }

  /// A filter for the 24 hours of [day] in Syria.
  static String _departsOn(DateTime day) {
    final start = DateTime(day.year, day.month, day.day);
    final end = DateTime(day.year, day.month, day.day + 1);
    return 'and(departure_time.gte.${SyriaTime.toTimestamp(start)},'
        'departure_time.lt.${SyriaTime.toTimestamp(end)})';
  }

  static _Row _draftValues(TripDraft draft) => {
    'p_assistant_id': draft.assistant.id,
    'p_origin_city': draft.origin,
    'p_destination_city': draft.destination,
    'p_departure_time': SyriaTime.toTimestamp(draft.departureAt),
    'p_arrival_time': SyriaTime.toTimestamp(draft.arrivalAt),
    'p_price_syp': draft.priceSyp,
    'p_rest_stops': [
      for (final stop in draft.restStops)
        {'name': stop.name.trim(), 'duration_minutes': stop.duration.inMinutes},
    ],
  };

  static Trip _trip(_Row row) {
    List<_Row> rows(String key, {String? orderedBy}) {
      final rows = (row[key] as List).cast<_Row>().toList();
      if (orderedBy != null) {
        rows.sort(
          (a, b) =>
              (a[orderedBy] as Comparable).compareTo(b[orderedBy] as Object),
        );
      }
      return rows;
    }

    return Trip(
      id: row['id'] as String,
      reference: '#TRP-${row['number']}',
      origin: row['origin_city'] as String,
      destination: row['destination_city'] as String,
      departureAt: SyriaTime.parse(row['departure_time'] as String),
      arrivalAt: SyriaTime.parse(row['arrival_time'] as String),
      // The seats this trip sells, even if the bus has changed since.
      bus: _bus(row['bus'] as _Row, seatCount: (row['seats'] as List).length),
      driver: _staff(row['driver'] as _Row),
      assistant: _staff(row['assistant'] as _Row),
      bookedSeats: rows('bookings')
          .where(
            (row) => const {'pending', 'confirmed'}.contains(row['status']),
          )
          .fold(0, (sum, row) => sum + (row['passengers_count'] as int)),
      priceSyp: (row['price_syp'] as num).round(),
      restStops: [
        for (final stop in rows('trip_rest_stops', orderedBy: 'position'))
          RestStop(
            name: stop['name'] as String,
            duration: Duration(minutes: stop['duration_minutes'] as int),
          ),
      ],
      expenses: [
        for (final expense in rows('expenses', orderedBy: 'created_at'))
          TripExpense(
            type: expense['type'] as String,
            amountSyp: (expense['amount'] as num).round(),
            description: expense['description'] as String,
            recordedOn: DateTime.parse(expense['recorded_on'] as String),
          ),
      ],
      status: TripStatus.values.byName(row['status'] as String),
    );
  }

  static TripBus _bus(_Row row, {required int seatCount}) => TripBus(
    id: row['id'] as String,
    plate: row['plate_number'] as String,
    name: row['name'] as String,
    seatCount: seatCount,
  );

  static TripStaff _staff(_Row row) =>
      TripStaff(id: row['id'] as String, name: row['full_name'] as String);
}
