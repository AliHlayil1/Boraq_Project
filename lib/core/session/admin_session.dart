/// The signed-in administrator and company shown by the admin shell.
class AdminSession {
  const AdminSession({
    required this.companyName,
    required this.companyCity,
    required this.isCompanyActive,
    required this.userName,
    required this.userInitials,
    required this.userRole,
    required this.unreadNotifications,
    required this.latestNotifications,
  });

  final String companyName;
  final String companyCity;
  final bool isCompanyActive;
  final String userName;
  final String userInitials;
  final String userRole;
  final int unreadNotifications;
  final List<AdminNotification> latestNotifications;

  String get userFirstName => userName.split(' ').first;
}

class AdminNotification {
  const AdminNotification({required this.title, required this.detail});

  final String title;
  final String detail;
}
