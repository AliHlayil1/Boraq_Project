import '../domain/company.dart';
import '../domain/platform_repository.dart';

/// Keeps sample companies in memory for the demo app.
class DemoPlatformRepository implements PlatformRepository {
  final List<Company> _companies = [
    Company(
      id: 'company-1',
      name: 'شركة الشام للنقل البري',
      city: 'دمشق',
      phone: '+963 11 223 4455',
      status: CompanyStatus.active,
      createdAt: DateTime(2026, 3, 14),
      employees: 14,
      assistants: 20,
      drivers: 28,
      buses: 32,
      tripsToday: 9,
      bookingsThisMonth: 412,
      ongoingTrips: 3,
      bookedTrips: 11,
      openBookings: 96,
    ),
    Company(
      id: 'company-2',
      name: 'شركة حلب إكسبرس',
      city: 'حلب',
      phone: '+963 21 334 7788',
      status: CompanyStatus.active,
      createdAt: DateTime(2026, 5, 2),
      employees: 9,
      assistants: 15,
      drivers: 22,
      buses: 28,
      tripsToday: 7,
      bookingsThisMonth: 305,
      ongoingTrips: 2,
      bookedTrips: 8,
      openBookings: 61,
    ),
    Company(
      id: 'company-3',
      name: 'شركة الساحل الذهبي',
      city: 'اللاذقية',
      phone: '+963 41 445 8899',
      status: CompanyStatus.stopping,
      createdAt: DateTime(2026, 6, 20),
      employees: 6,
      assistants: 10,
      drivers: 12,
      buses: 14,
      tripsToday: 2,
      bookingsThisMonth: 88,
      ongoingTrips: 1,
      bookedTrips: 2,
      openBookings: 17,
    ),
    Company(
      id: 'company-4',
      name: 'شركة النجم للسفر',
      city: 'حمص',
      phone: null,
      status: CompanyStatus.inactive,
      createdAt: DateTime(2026, 8, 9),
      employees: 2,
      assistants: 3,
      drivers: 5,
      buses: 6,
    ),
  ];

  final List<CompanyAdmin> _admins = [
    _admin(1, 'company-1', 'سامر العلي', '0933 610 245', 'samer@example.com'),
    _admin(2, 'company-2', 'مازن الحلبي', '0944 218 730', 'mazen@example.com'),
    _admin(3, 'company-3', 'وسيم سليمان', null, 'wasim@example.com'),
    _admin(
      4,
      'company-4',
      'فراس الحمصي',
      '0955 301 882',
      'firas@example.com',
      isActive: false,
    ),
  ];

  static CompanyAdmin _admin(
    int number,
    String companyId,
    String name,
    String? phone,
    String email, {
    bool isActive = true,
  }) => CompanyAdmin(
    id: 'admin-$number',
    companyId: companyId,
    companyName: '',
    name: name,
    phone: phone,
    email: email,
    isActive: isActive,
  );

  static CompanyAdmin _copy(
    CompanyAdmin admin, {
    String companyName = '',
    bool? isActive,
  }) => CompanyAdmin(
    id: admin.id,
    companyId: admin.companyId,
    companyName: companyName,
    name: admin.name,
    phone: admin.phone,
    email: admin.email,
    isActive: isActive ?? admin.isActive,
  );

  @override
  Future<Platform> loadPlatform() async => Platform(
    isDemo: true,
    companies: List.unmodifiable(_companies),
    admins: [
      for (final admin in _admins)
        _copy(
          admin,
          companyName: _companies
              .firstWhere((company) => company.id == admin.companyId)
              .name,
        ),
    ],
  );

  @override
  Future<void> addCompany(CompanyDetails details, NewCompanyAdmin admin) async {
    final id = 'company-${_companies.length + 1}';
    _companies.add(
      Company(
        id: id,
        name: details.name.trim(),
        city: details.city,
        phone: details.phone,
        status: CompanyStatus.active,
        createdAt: DateTime.now(),
      ),
    );
    await addAdmin(id, admin);
  }

  @override
  Future<void> addAdmin(String companyId, NewCompanyAdmin admin) async =>
      _admins.add(
        _admin(
          _admins.length + 1,
          companyId,
          admin.name.trim(),
          admin.phone,
          admin.email.trim(),
        ),
      );

  @override
  Future<void> updateCompany(String companyId, CompanyDetails details) async =>
      _change(companyId, details: details);

  @override
  Future<bool> deactivateCompany(String companyId) async {
    final company = _companies.firstWhere((it) => it.id == companyId);
    final isDone = !company.hasOpenTrips;
    _change(
      companyId,
      status: isDone ? CompanyStatus.inactive : CompanyStatus.stopping,
    );
    return isDone;
  }

  @override
  Future<void> activateCompany(String companyId) async =>
      _change(companyId, status: CompanyStatus.active);

  @override
  Future<void> setAdminActive(String adminId, {required bool isActive}) async {
    final index = _admins.indexWhere((admin) => admin.id == adminId);
    _admins[index] = _copy(_admins[index], isActive: isActive);
  }

  void _change(
    String companyId, {
    CompanyDetails? details,
    CompanyStatus? status,
  }) {
    final index = _companies.indexWhere((company) => company.id == companyId);
    final old = _companies[index];
    _companies[index] = Company(
      id: old.id,
      name: details?.name.trim() ?? old.name,
      city: details == null ? old.city : details.city,
      phone: details == null ? old.phone : details.phone,
      status: status ?? old.status,
      createdAt: old.createdAt,
      employees: old.employees,
      assistants: old.assistants,
      drivers: old.drivers,
      buses: old.buses,
      tripsToday: old.tripsToday,
      bookingsThisMonth: old.bookingsThisMonth,
      ongoingTrips: old.ongoingTrips,
      bookedTrips: old.bookedTrips,
      openBookings: old.openBookings,
    );
  }
}
