enum CompanyStatus {
  active,

  /// New bookings are stopped; the staff finish the trips already booked.
  stopping,

  /// Its staff cannot use the applications.
  inactive,
}

/// A transport company, with counts only: the platform never sees its
/// passengers, drivers, staff names or money.
class Company {
  const Company({
    required this.id,
    required this.name,
    required this.city,
    required this.phone,
    required this.status,
    required this.createdAt,
    this.employees = 0,
    this.assistants = 0,
    this.drivers = 0,
    this.buses = 0,
    this.tripsToday = 0,
    this.bookingsThisMonth = 0,
    this.ongoingTrips = 0,
    this.bookedTrips = 0,
    this.openBookings = 0,
  });

  final String id;
  final String name;
  final String? city;
  final String? phone;
  final CompanyStatus status;
  final DateTime createdAt;

  final int employees;
  final int assistants;
  final int drivers;
  final int buses;

  /// Departures today, without cancelled trips.
  final int tripsToday;

  /// Made this month and neither rejected nor cancelled.
  final int bookingsThisMonth;

  /// Trips under way.
  final int ongoingTrips;

  /// Scheduled trips that people have booked.
  final int bookedTrips;

  /// Pending and confirmed bookings on [ongoingTrips] and [bookedTrips].
  final int openBookings;

  int get staff => employees + assistants;

  /// Whether trips must end before the company can be deactivated.
  bool get hasOpenTrips => ongoingTrips + bookedTrips > 0;

  /// Whether [query] occurs in the name, city or phone.
  bool matches(String query) => '$name ${city ?? ''} ${phone ?? ''}'
      .toLowerCase()
      .contains(query.trim().toLowerCase());
}

class CompanyAdmin {
  const CompanyAdmin({
    required this.id,
    required this.companyId,
    required this.companyName,
    required this.name,
    required this.phone,
    required this.email,
    required this.isActive,
  });

  final String id;
  final String companyId;
  final String companyName;
  final String name;
  final String? phone;
  final String email;
  final bool isActive;

  /// Whether [query] occurs in the name, email, phone or company.
  bool matches(String query) => '$name $email ${phone ?? ''} $companyName'
      .toLowerCase()
      .contains(query.trim().toLowerCase());
}

/// Everything the Super Admin manages.
class Platform {
  const Platform({
    required this.isDemo,
    required this.companies,
    required this.admins,
  });

  /// Whether the values are samples rather than real records.
  final bool isDemo;
  final List<Company> companies;
  final List<CompanyAdmin> admins;

  Company? company(String id) =>
      companies.where((company) => company.id == id).firstOrNull;

  List<CompanyAdmin> adminsOf(String companyId) => [
    for (final admin in admins)
      if (admin.companyId == companyId) admin,
  ];

  int count(CompanyStatus status) =>
      companies.where((company) => company.status == status).length;

  int total(int Function(Company company) of) =>
      companies.fold(0, (sum, company) => sum + of(company));
}

class CompanyDetails {
  const CompanyDetails({
    required this.name,
    required this.city,
    required this.phone,
  });

  final String name;
  final String? city;
  final String? phone;
}

/// An account to create, with the password the Super Admin hands over.
class NewCompanyAdmin {
  const NewCompanyAdmin({
    required this.name,
    required this.phone,
    required this.email,
    required this.password,
  });

  static const minPasswordLength = 8;

  final String name;
  final String? phone;
  final String email;
  final String password;
}

enum PlatformRefusal {
  notAllowed,
  emailTaken,
  weakPassword,
  invalidDetails,

  /// The server function that creates accounts is not deployed.
  serviceMissing,
}

class PlatformRefusedException implements Exception {
  const PlatformRefusedException(this.refusal);

  final PlatformRefusal refusal;

  @override
  String toString() => 'PlatformRefusedException: ${refusal.name}';
}
