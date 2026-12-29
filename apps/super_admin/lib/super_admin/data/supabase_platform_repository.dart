import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:boraq_shared/core/time/syria_time.dart';

import '../domain/company.dart';
import '../domain/platform_repository.dart';

class SupabasePlatformRepository implements PlatformRepository {
  const SupabasePlatformRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Platform> loadPlatform() async {
    final overview = await _translated(
      () => _client.rpc<Map<String, dynamic>>('platform_overview'),
    );
    final companies = [
      for (final row in overview['companies'] as List)
        _company(row as Map<String, dynamic>),
    ];
    final names = {for (final company in companies) company.id: company.name};
    return Platform(
      isDemo: false,
      companies: companies,
      admins: [
        for (final row in overview['admins'] as List)
          CompanyAdmin(
            id: row['id'] as String,
            companyId: row['company_id'] as String,
            companyName: names[row['company_id']]!,
            name: row['full_name'] as String,
            phone: row['phone'] as String?,
            email: row['email'] as String? ?? '',
            isActive: row['is_active'] as bool,
          ),
      ],
    );
  }

  static Company _company(Map<String, dynamic> row) => Company(
    id: row['id'] as String,
    name: row['name'] as String,
    city: row['city'] as String?,
    phone: row['phone'] as String?,
    status: switch ((row['is_active'], row['accepts_bookings'])) {
      (false, _) => CompanyStatus.inactive,
      (_, false) => CompanyStatus.stopping,
      _ => CompanyStatus.active,
    },
    createdAt: SyriaTime.parse(row['created_at'] as String),
    employees: row['employees'] as int,
    assistants: row['assistants'] as int,
    drivers: row['drivers'] as int,
    buses: row['buses'] as int,
    tripsToday: row['trips_today'] as int,
    bookingsThisMonth: row['bookings_this_month'] as int,
    ongoingTrips: row['ongoing_trips'] as int,
    bookedTrips: row['booked_trips'] as int,
    openBookings: row['open_bookings'] as int,
  );

  @override
  Future<void> addCompany(CompanyDetails details, NewCompanyAdmin admin) =>
      _createAdmin(admin, {'company': _details(details)});

  @override
  Future<void> addAdmin(String companyId, NewCompanyAdmin admin) =>
      _createAdmin(admin, {'company_id': companyId});

  static Map<String, String?> _details(CompanyDetails details) => {
    'name': details.name.trim(),
    'city': _optional(details.city),
    'phone': _optional(details.phone),
  };

  static String? _optional(String? text) {
    final trimmed = text?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Accounts are created with the secret key, so a server function does it.
  Future<void> _createAdmin(
    NewCompanyAdmin admin,
    Map<String, Object?> company,
  ) async {
    try {
      await _client.functions.invoke(
        'create-company-admin',
        body: {
          'full_name': admin.name.trim(),
          'phone': _optional(admin.phone),
          'email': admin.email.trim(),
          'password': admin.password,
          ...company,
        },
      );
    } on FunctionException catch (error) {
      final details = error.details;
      final refusal = switch (details is Map ? details['error'] : null) {
        'not_allowed' => PlatformRefusal.notAllowed,
        'email_taken' => PlatformRefusal.emailTaken,
        'weak_password' => PlatformRefusal.weakPassword,
        'invalid' => PlatformRefusal.invalidDetails,
        _ => error.status == 404 ? PlatformRefusal.serviceMissing : null,
      };
      if (refusal == null) rethrow;
      throw PlatformRefusedException(refusal);
    }
  }

  @override
  Future<void> updateCompany(String companyId, CompanyDetails details) =>
      _translated(() async {
        final updated = await _client
            .from('companies')
            .update(_details(details))
            .eq('id', companyId)
            .select('id');
        // Rows the caller may not change are skipped without an error.
        if (updated.isEmpty) {
          throw const PlatformRefusedException(PlatformRefusal.notAllowed);
        }
      });

  @override
  Future<bool> deactivateCompany(String companyId) => _translated(
    () => _client.rpc<bool>(
      'deactivate_company',
      params: {'p_company_id': companyId},
    ),
  );

  @override
  Future<void> activateCompany(String companyId) => _translated(
    () => _client.rpc<void>(
      'activate_company',
      params: {'p_company_id': companyId},
    ),
  );

  @override
  Future<void> setAdminActive(String adminId, {required bool isActive}) =>
      _translated(
        () => _client.rpc<void>(
          'set_account_active',
          params: {'p_user_id': adminId, 'p_is_active': isActive},
        ),
      );

  static Future<T> _translated<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on PostgrestException catch (error) {
      if (error.message == 'not_allowed' || error.code == '42501') {
        throw const PlatformRefusedException(PlatformRefusal.notAllowed);
      }
      rethrow;
    }
  }
}
