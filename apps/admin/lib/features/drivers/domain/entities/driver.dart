enum DriverStatus { available, onTrip, inactive }

/// A record kept by the company. Drivers have no account.
class Driver {
  const Driver({
    required this.id,
    required this.name,
    required this.phone,
    required this.licenseNumber,
    required this.isActive,
    required this.isOnTrip,
  });

  final String id;
  final String name;
  final String phone;
  final String? licenseNumber;

  /// Whether new trips can use the driver.
  final bool isActive;

  /// Whether one of their trips is under way.
  final bool isOnTrip;

  DriverStatus get status => isOnTrip
      ? DriverStatus.onTrip
      : isActive
      ? DriverStatus.available
      : DriverStatus.inactive;

  /// Whether [query] occurs in the name, phone or license number.
  bool matches(String query) => '$name $phone ${licenseNumber ?? ''}'
      .toLowerCase()
      .contains(query.trim().toLowerCase());
}

class DriverRoster {
  const DriverRoster({required this.drivers, required this.isDemo});

  final List<Driver> drivers;

  /// Whether the values are samples rather than the company's own records.
  final bool isDemo;

  int count(DriverStatus status) =>
      drivers.where((driver) => driver.status == status).length;
}
