import '../entities/staff_member.dart';

/// Refused changes are reported as [StaffRefusedException].
abstract interface class StaffRepository {
  /// Employees and assistants of the company, by name.
  Future<StaffOverview> loadStaff();

  Future<void> createStaff(NewStaff staff);

  Future<void> updateStaff(String memberId, StaffDetails details);
}
