import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:boraq_shared/core/data/current_company.dart';

import '../../domain/entities/driver.dart';
import '../../domain/entities/driver_draft.dart';
import '../../domain/repositories/drivers_repository.dart';

/// The signed-in company's drivers, as the database's access rules allow.
class SupabaseDriversRepository implements DriversRepository {
  const SupabaseDriversRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<DriverRoster> loadDrivers() async {
    final rows = await _client
        .from('drivers')
        .select('id,full_name,phone,license_number,is_active,trips(id)')
        // Narrows the embedded trips, not the drivers.
        .eq('trips.status', 'ongoing')
        .order('full_name', ascending: true);
    return DriverRoster(
      isDemo: false,
      drivers: [
        for (final row in rows)
          Driver(
            id: row['id'] as String,
            name: row['full_name'] as String,
            phone: row['phone'] as String,
            licenseNumber: row['license_number'] as String?,
            isActive: row['is_active'] as bool,
            isOnTrip: (row['trips'] as List).isNotEmpty,
          ),
      ],
    );
  }

  @override
  Future<void> addDriver(DriverDraft draft) => _change(() async {
    await _client.from('drivers').insert({
      ..._values(draft),
      'company_id': await currentCompanyId(_client),
    });
  });

  @override
  Future<void> updateDriver(String driverId, DriverDraft draft) =>
      _change(() async {
        final updated = await _client
            .from('drivers')
            .update(_values(draft))
            .eq('id', driverId)
            .select('id');
        // Rows the caller may not change are skipped without an error.
        if (updated.isEmpty) throw const DriverChangeNotAllowedException();
      });

  static Map<String, dynamic> _values(DriverDraft draft) => {
    'full_name': draft.name,
    'phone': draft.phone,
    'license_number': draft.licenseNumber,
    'is_active': draft.isActive,
  };

  static Future<void> _change(Future<void> Function() action) async {
    try {
      await action();
    } on PostgrestException catch (error) {
      if (error.code == '42501') throw const DriverChangeNotAllowedException();
      rethrow;
    }
  }
}
