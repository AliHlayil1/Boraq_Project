/// What the administrator enters to add or edit a driver.
class DriverDraft {
  DriverDraft({
    required String name,
    required String phone,
    required String? licenseNumber,
    required this.isActive,
  }) : name = name.trim(),
       phone = phone.trim(),
       licenseNumber = switch (licenseNumber?.trim()) {
         '' => null,
         final number => number,
       };

  final String name;
  final String phone;

  /// Null when it is not known.
  final String? licenseNumber;
  final bool isActive;

  bool get isValid => name.isNotEmpty && phone.isNotEmpty;
}

/// The caller's account may not change drivers.
class DriverChangeNotAllowedException implements Exception {
  const DriverChangeNotAllowedException();
}
