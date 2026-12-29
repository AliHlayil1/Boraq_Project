import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:boraq_shared/core/data/fetch_all.dart';
import 'package:boraq_shared/core/time/syria_time.dart';
import 'package:boraq_shared/features/trips/domain/entities/trip.dart';

import '../domain/assigned_trip.dart';
import '../domain/assistant_repository.dart';

typedef _Row = Map<String, dynamic>;

/// The signed-in assistant's trips. The database decides which rows are
/// visible and which changes are accepted.
class SupabaseAssistantRepository implements AssistantRepository {
  const SupabaseAssistantRepository(this._client, {this._now = SyriaTime.now});

  final SupabaseClient _client;
  final DateTime Function() _now;

  static const _tripColumns =
      'id,number,origin_city,destination_city,departure_time,arrival_time,'
      'status,started_at,ended_at,bus:buses(name,plate_number),'
      'trip_rest_stops(name,duration_minutes,position)';

  static const _refusals = {
    'not_allowed': AssistantRefusal.notAllowed,
    'trip_not_scheduled': AssistantRefusal.tripChanged,
    'trip_not_ongoing': AssistantRefusal.tripChanged,
    'ticket_invalid': AssistantRefusal.ticketInvalid,
    'already_boarded': AssistantRefusal.alreadyBoarded,
  };

  static final _ticketCode = RegExp(
    r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  @override
  Future<AssignedTrips> loadTrips() async {
    final (trips, drivers) = await (
      fetchAll(
        () => _client
            .from('trips')
            .select(_tripColumns)
            .order('departure_time', ascending: true)
            .order('id', ascending: true),
      ),
      fetchAll(
        () => _client
            .from('assigned_trip_drivers')
            .select('trip_id,full_name,phone')
            .order('trip_id', ascending: true),
      ),
    ).wait;
    final driverOf = {
      for (final row in drivers)
        row['trip_id'] as String: (
          name: row['full_name'] as String,
          phone: row['phone'] as String,
        ),
    };
    return AssignedTrips(
      generatedAt: _now(),
      isDemo: false,
      trips: [
        for (final row in trips)
          // A trip assigned between the two answers waits for the next load.
          if (driverOf[row['id']] case final driver?) _trip(row, driver),
      ],
    );
  }

  @override
  Future<List<TripPassenger>> loadPassengers(String tripId) async {
    final rows = await fetchAll(
      () => _client
          .from('passengers')
          .select('id,full_name,seat_number,is_boarded')
          .eq('trip_id', tripId)
          .order('id', ascending: true),
    );
    return [for (final row in rows) _passenger(row, id: 'id')]
      ..sort(TripPassenger.bySeat);
  }

  @override
  Future<void> startTrip(String tripId) => _call(
    () => _client.rpc<void>('start_trip', params: {'p_trip_id': tripId}),
  );

  @override
  Future<void> endTrip(String tripId) =>
      _call(() => _client.rpc<void>('end_trip', params: {'p_trip_id': tripId}));

  @override
  Future<ScannedBooking> scanTicket(String code) async {
    final token = code.trim();
    if (!_ticketCode.hasMatch(token)) {
      throw const AssistantRefusedException(AssistantRefusal.ticketInvalid);
    }
    final rows = await _call(
      () => _client.rpc<List<dynamic>>(
        'scan_booking',
        params: {'p_qr_token': token},
      ),
    );
    final passengers = [
      for (final row in rows.cast<_Row>()) _passenger(row, id: 'passenger_id'),
    ]..sort(TripPassenger.bySeat);
    // The ticket may be for another trip of the same assistant.
    final owner = await _client
        .from('passengers')
        .select('trip_id')
        .eq('id', passengers.first.id)
        .single();
    return ScannedBooking(
      tripId: owner['trip_id'] as String,
      passengers: passengers,
    );
  }

  @override
  Future<void> boardPassenger(String passengerId) => _call(
    () => _client.rpc<void>(
      'board_passenger',
      params: {'p_passenger_id': passengerId},
    ),
  );

  static Future<T> _call<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PostgrestException catch (error) {
      final refusal = _refusals[error.message];
      if (refusal == null) rethrow;
      throw AssistantRefusedException(refusal);
    }
  }

  static AssignedTrip _trip(_Row row, DriverContact driver) {
    final bus = row['bus'] as _Row;
    final stops = (row['trip_rest_stops'] as List).cast<_Row>().toList()
      ..sort((a, b) => (a['position'] as int).compareTo(b['position'] as int));
    DateTime? time(String column) => switch (row[column]) {
      final String timestamp => SyriaTime.parse(timestamp),
      _ => null,
    };
    return AssignedTrip(
      id: row['id'] as String,
      reference: '#TRP-${row['number']}',
      origin: row['origin_city'] as String,
      destination: row['destination_city'] as String,
      departureAt: SyriaTime.parse(row['departure_time'] as String),
      arrivalAt: SyriaTime.parse(row['arrival_time'] as String),
      status: TripStatus.values.byName(row['status'] as String),
      busName: bus['name'] as String,
      busPlate: bus['plate_number'] as String,
      driver: driver,
      restStops: [
        for (final stop in stops)
          RestStop(
            name: stop['name'] as String,
            duration: Duration(minutes: stop['duration_minutes'] as int),
          ),
      ],
      startedAt: time('started_at'),
      endedAt: time('ended_at'),
    );
  }

  static TripPassenger _passenger(_Row row, {required String id}) =>
      TripPassenger(
        id: row[id] as String,
        name: row['full_name'] as String,
        seat: row['seat_number'] as String? ?? '',
        isBoarded: row['is_boarded'] as bool,
      );
}
