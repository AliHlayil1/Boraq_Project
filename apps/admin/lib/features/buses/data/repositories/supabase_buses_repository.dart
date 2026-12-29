import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:boraq_shared/core/data/current_company.dart';
import 'package:boraq_shared/core/seating/seat_layout.dart';

import '../../domain/entities/bus.dart';
import '../../domain/entities/bus_draft.dart';
import '../../domain/repositories/buses_repository.dart';

/// The signed-in company's buses, as the database's access rules allow.
class SupabaseBusesRepository implements BusesRepository {
  const SupabaseBusesRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<BusFleet> loadBuses() async {
    final rows = await _client
        .from('buses')
        .select('id,name,plate_number,seat_layout,is_active,trips(id)')
        // Narrows the embedded trips, not the buses.
        .eq('trips.status', 'ongoing')
        .order('plate_number', ascending: true);
    return BusFleet(
      isDemo: false,
      buses: [
        for (final row in rows)
          Bus(
            id: row['id'] as String,
            name: row['name'] as String,
            plate: row['plate_number'] as String,
            layout: SeatLayout.fromJson(
              row['seat_layout'] as Map<String, dynamic>,
            ),
            isActive: row['is_active'] as bool,
            isOnTrip: (row['trips'] as List).isNotEmpty,
          ),
      ],
    );
  }

  @override
  Future<void> addBus(BusDraft draft) => _change(() async {
    await _client.from('buses').insert({
      ..._values(draft),
      'company_id': await currentCompanyId(_client),
    });
  });

  @override
  Future<void> updateBus(String busId, BusDraft draft) => _change(() async {
    final updated = await _client
        .from('buses')
        .update(_values(draft))
        .eq('id', busId)
        .select('id');
    // Rows the caller may not change are skipped without an error.
    if (updated.isEmpty) {
      throw const BusRefusedException(BusRefusal.notAllowed);
    }
  });

  static Map<String, dynamic> _values(BusDraft draft) => {
    'name': draft.name.trim(),
    'plate_number': draft.plate.trim(),
    'total_seats': draft.layout.seats.length,
    'seat_layout': draft.layout.toJson(),
    'is_active': draft.isActive,
  };

  static Future<void> _change(Future<void> Function() action) async {
    try {
      await action();
    } on PostgrestException catch (error) {
      throw switch (error.code) {
        '42501' => const BusRefusedException(BusRefusal.notAllowed),
        '23505' => const BusRefusedException(BusRefusal.plateTaken),
        _ => error,
      };
    }
  }
}
