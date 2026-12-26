import '../navigation/admin_destination.dart';

/// The roles that work in the company dashboard.
enum AdminRole {
  companyAdmin('مدير الشركة'),
  employee('موظف');

  const AdminRole(this.label);

  final String label;
}

/// The signed-in staff member and company shown by the admin shell.
class AdminSession {
  const AdminSession({
    required this.companyName,
    required this.companyCity,
    required this.userName,
    required this.role,
    required this.unreadNotifications,
    required this.latestNotifications,
  });

  final String companyName;
  final String? companyCity;
  final String userName;
  final AdminRole role;
  final int unreadNotifications;
  final List<AdminNotification> latestNotifications;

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

class AdminNotification {
  const AdminNotification({required this.title, required this.detail});

  final String title;
  final String detail;
}
