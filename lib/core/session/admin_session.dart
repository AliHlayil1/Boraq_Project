import '../navigation/admin_destination.dart';

/// Who signs in. Admins and employees use the company dashboard; assistants, the
/// Super Admin and customers have their own apps. Each application accepts only
/// its roles at sign-in.
enum AdminRole {
  superAdmin('المشرف العام'),
  companyAdmin('مدير الشركة'),
  employee('موظف'),
  assistant('مساعد السائق'),
  customer('مسافر');

  const AdminRole(this.label);

  final String label;
}

/// The signed-in user and their company. The Super Admin and customers belong to
/// no company, so [platformName] stands in for it.
class AdminSession {
  const AdminSession({
    required this.companyName,
    required this.companyCity,
    this.companyPhone,
    required this.userName,
    this.userPhone,
    this.userEmail,
    required this.role,
  });

  static const platformName = 'منصة بُراق';

  final String companyName;
  final String? companyCity;
  final String? companyPhone;
  final String userName;
  final String? userPhone;
  final String? userEmail;
  final AdminRole role;

  AdminSession withProfile({required String name, required String? phone}) =>
      AdminSession(
        companyName: companyName,
        companyCity: companyCity,
        companyPhone: companyPhone,
        userName: name,
        userPhone: phone,
        userEmail: userEmail,
        role: role,
      );

  /// Employees see the operations and book at the office; only the company admin
  /// manages the rest. The database enforces the same rules.
  bool canOpen(AdminDestination destination) =>
      !destination.isAdminOnly || role == AdminRole.companyAdmin;

  bool get canManageTrips => role == AdminRole.companyAdmin;
  bool get canManageBuses => role == AdminRole.companyAdmin;
  bool get canManageDrivers => role == AdminRole.companyAdmin;

  /// Confirms and rejects bookings, and answers cancellation requests.
  bool get canReviewBookings => role == AdminRole.companyAdmin;

  String get userFirstName => userName.split(' ').first;

  /// The first letters of up to two names, without the Arabic article.
  String get userInitials => userName
      .split(' ')
      .map(
        (name) => name.length > 2 ? name.replaceFirst(RegExp('^ال'), '') : name,
      )
      .where((name) => name.isNotEmpty)
      .take(2)
      .map((name) => name[0])
      .join();
}
