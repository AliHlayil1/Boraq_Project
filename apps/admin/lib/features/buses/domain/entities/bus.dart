import 'package:boraq_shared/core/seating/seat_layout.dart';

enum BusStatus { available, onTrip, inactive }

class Bus {
  const Bus({
    required this.id,
    required this.name,
    required this.plate,
    required this.layout,
    required this.isActive,
    required this.isOnTrip,
  });

  final String id;
  final String name;
  final String plate;
  final SeatLayout layout;

  /// Whether new trips can use the bus.
  final bool isActive;

  /// Whether one of its trips is under way.
  final bool isOnTrip;

  BusStatus get status => isOnTrip
      ? BusStatus.onTrip
      : isActive
      ? BusStatus.available
      : BusStatus.inactive;

  bool matches(String query) =>
      '$plate $name'.toLowerCase().contains(query.trim().toLowerCase());
}

class BusFleet {
  const BusFleet({required this.buses, required this.isDemo});

  final List<Bus> buses;

  /// Whether the values are samples rather than the company's own records.
  final bool isDemo;

  int count(BusStatus status) =>
      buses.where((bus) => bus.status == status).length;
}
