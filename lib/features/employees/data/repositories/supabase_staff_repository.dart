import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/staff_member.dart';
import '../../domain/repositories/staff_repository.dart';

class SupabaseStaffRepository implements StaffRepository {
  const SupabaseStaffRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<StaffOverview> loadStaff() async {
    final rows = await _client
        .from('profiles')
        .select('id,full_name,phone,role,is_active')
        .inFilter('role', [for (final role in StaffRole.values) role.name])
        .order('full_name', ascending: true);
    return StaffOverview(
      isDemo: false,
      members: [
        for (final row in rows)
          StaffMember(
            id: row['id'] as String,
            name: row['full_name'] as String,
            phone: row['phone'] as String?,
            role: StaffRole.values.byName(row['role'] as String),
            isActive: row['is_active'] as bool,
          ),
      ],
    );
  }

  /// Accounts are created with the secret key, so a server function does it.
  @override
  Future<void> createStaff(NewStaff staff) async {
    try {
      await _client.functions.invoke(
        'create-staff',
        body: {
          'full_name': staff.name.trim(),
          'phone': staff.phone?.trim(),
          'role': staff.role.name,
          'email': staff.email.trim(),
          'password': staff.password,
        },
      );
    } on FunctionException catch (error) {
      final details = error.details;
      final refusal = switch (details is Map ? details['error'] : null) {
        'not_allowed' => StaffRefusal.notAllowed,
        'email_taken' => StaffRefusal.emailTaken,
        'weak_password' => StaffRefusal.weakPassword,
        'invalid' => StaffRefusal.invalidDetails,
        _ => error.status == 404 ? StaffRefusal.serviceMissing : null,
      };
      if (refusal == null) rethrow;
      throw StaffRefusedException(refusal);
    }
  }

  @override
  Future<void> updateStaff(String memberId, StaffDetails details) async {
    try {
      await _client.rpc<void>(
        'update_staff',
        params: {
          'p_user_id': memberId,
          'p_full_name': details.name.trim(),
          'p_phone': details.phone?.trim(),
          'p_is_active': details.isActive,
        },
      );
    } on PostgrestException catch (error) {
      if (error.message == 'not_allowed' || error.code == '42501') {
        throw const StaffRefusedException(StaffRefusal.notAllowed);
      }
      rethrow;
    }
  }
}
