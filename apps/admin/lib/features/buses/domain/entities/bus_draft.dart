import 'package:boraq_shared/core/seating/seat_layout.dart';

/// What the administrator enters to add or edit a bus.
class BusDraft {
  const BusDraft({
    required this.name,
    required this.plate,
    required this.layout,
    required this.isActive,
  });

  final String name;
  final String plate;
  final SeatLayout layout;
  final bool isActive;

  bool get isValid =>
      name.trim().isNotEmpty &&
      plate.trim().isNotEmpty &&
      layout.seats.isNotEmpty;
}

enum BusRefusal {
  notAllowed,

  /// Another bus of the company has the plate.
  plateTaken,
}

class BusRefusedException implements Exception {
  const BusRefusedException(this.refusal);

  final BusRefusal refusal;

  @override
  String toString() => 'BusRefusedException: ${refusal.name}';
}
