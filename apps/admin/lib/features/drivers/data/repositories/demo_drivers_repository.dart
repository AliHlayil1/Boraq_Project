import '../../domain/entities/driver.dart';
import '../../domain/entities/driver_draft.dart';
import '../../domain/repositories/drivers_repository.dart';

/// Keeps sample drivers in memory for the demo app.
class DemoDriversRepository implements DriversRepository {
  final List<Driver> _drivers = [
    _sample(1, 'خالد المحمد', '0932 114 509', license: '40218', isOnTrip: true),
    _sample(2, 'ماهر الصباغ', '0944 882 310', license: '38754'),
    _sample(3, 'باسل ديب', '0955 419 772'),
    _sample(4, 'عماد الدين حسن', '0988 654 201', license: '51096'),
    _sample(5, 'ياسر قاسم', '0933 207 648', license: '44731'),
    _sample(6, 'أحمد العبدالله', '0991 530 826'),
    _sample(7, 'نبيل الخطيب', '0966 375 194', isActive: false),
  ];

  static Driver _sample(
    int number,
    String name,
    String phone, {
    String? license,
    bool isActive = true,
    bool isOnTrip = false,
  }) => Driver(
    id: 'driver-$number',
    name: name,
    phone: phone,
    licenseNumber: license,
    isActive: isActive,
    isOnTrip: isOnTrip,
  );

  @override
  Future<DriverRoster> loadDrivers() async =>
      DriverRoster(isDemo: true, drivers: List.unmodifiable(_drivers));

  @override
  Future<void> addDriver(DriverDraft draft) async => _drivers.add(
    _build('driver-${_drivers.length + 1}', draft, isOnTrip: false),
  );

  @override
  Future<void> updateDriver(String driverId, DriverDraft draft) async {
    final index = _drivers.indexWhere((driver) => driver.id == driverId);
    _drivers[index] = _build(
      driverId,
      draft,
      isOnTrip: _drivers[index].isOnTrip,
    );
  }

  static Driver _build(
    String id,
    DriverDraft draft, {
    required bool isOnTrip,
  }) => Driver(
    id: id,
    name: draft.name,
    phone: draft.phone,
    licenseNumber: draft.licenseNumber,
    isActive: draft.isActive,
    isOnTrip: isOnTrip,
  );
}
