/// The roles a company admin gives. An assistant is not a kind of employee.
enum StaffRole { employee, assistant }

class StaffMember {
  const StaffMember({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    required this.isActive,
  });

  final String id;
  final String name;
  final String? phone;
  final StaffRole role;

  /// Whether the account can be used.
  final bool isActive;

  /// Whether [query] occurs in the name or phone.
  bool matches(String query) =>
      '$name ${phone ?? ''}'.toLowerCase().contains(query.trim().toLowerCase());
}

class StaffOverview {
  const StaffOverview({required this.isDemo, required this.members});

  /// Whether the values are samples rather than the company's own records.
  final bool isDemo;
  final List<StaffMember> members;

  int count(StaffRole role) =>
      members.where((member) => member.role == role).length;
}

/// The details that can change after the account was created.
class StaffDetails {
  const StaffDetails({
    required this.name,
    required this.phone,
    required this.isActive,
  });

  final String name;
  final String? phone;
  final bool isActive;
}

/// An account to create, with the password the admin hands over.
class NewStaff {
  const NewStaff({
    required this.name,
    required this.phone,
    required this.role,
    required this.email,
    required this.password,
  });

  static const minPasswordLength = 8;

  final String name;
  final String? phone;
  final StaffRole role;
  final String email;
  final String password;
}

enum StaffRefusal {
  notAllowed,
  emailTaken,
  weakPassword,
  invalidDetails,

  /// The server function that creates accounts is not deployed.
  serviceMissing,
}

class StaffRefusedException implements Exception {
  const StaffRefusedException(this.refusal);

  final StaffRefusal refusal;

  @override
  String toString() => 'StaffRefusedException: ${refusal.name}';
}
