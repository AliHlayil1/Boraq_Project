import 'company.dart';

/// Known failures are reported as [PlatformRefusedException].
abstract interface class PlatformRepository {
  Future<Platform> loadPlatform();

  /// Creates the company and its first admin, or neither.
  Future<void> addCompany(CompanyDetails details, NewCompanyAdmin admin);

  Future<void> updateCompany(String companyId, CompanyDetails details);

  /// Stops new bookings, and deactivates the company once no booked trip is
  /// left. Returns whether it is now deactivated.
  Future<bool> deactivateCompany(String companyId);

  /// Opens a stopped or deactivated company and its bookings again.
  Future<void> activateCompany(String companyId);

  Future<void> addAdmin(String companyId, NewCompanyAdmin admin);

  Future<void> setAdminActive(String adminId, {required bool isActive});
}
