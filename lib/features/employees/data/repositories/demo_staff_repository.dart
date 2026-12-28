import '../../domain/entities/staff_member.dart';
import '../../domain/repositories/staff_repository.dart';

/// Keeps sample staff in memory for the demo app.
class DemoStaffRepository implements StaffRepository {
  final List<StaffMember> _members = [
    _sample(1, 'سمير الشهابي', '0933 610 245', StaffRole.employee),
    _sample(2, 'هبة الكيلاني', '0944 218 730', StaffRole.employee),
    _sample(3, 'نور الهدى الشعار', null, StaffRole.employee, isActive: false),
    _sample(4, 'سامر حداد', '0955 301 882', StaffRole.assistant),
    _sample(5, 'رامي الأحمد', '0988 412 067', StaffRole.assistant),
  ];

  static StaffMember _sample(
    int number,
    String name,
    String? phone,
    StaffRole role, {
    bool isActive = true,
  }) => StaffMember(
    id: 'staff-$number',
    name: name,
    phone: phone,
    role: role,
    isActive: isActive,
  );

  @override
  Future<StaffOverview> loadStaff() async =>
      StaffOverview(isDemo: true, members: List.unmodifiable(_members));

  @override
  Future<void> createStaff(NewStaff staff) async => _members.add(
    _sample(
      _members.length + 1,
      staff.name.trim(),
      staff.phone?.trim(),
      staff.role,
    ),
  );

  @override
  Future<void> updateStaff(String memberId, StaffDetails details) async {
    final index = _members.indexWhere((member) => member.id == memberId);
    _members[index] = StaffMember(
      id: memberId,
      name: details.name.trim(),
      phone: details.phone?.trim(),
      role: _members[index].role,
      isActive: details.isActive,
    );
  }
}
