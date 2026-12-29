import 'package:boraq_shared/core/time/boraq_period.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';

import '../../../bookings/domain/repositories/bookings_repository.dart';
import '../../domain/entities/trip_passenger.dart';
import '../../domain/repositories/passengers_repository.dart';

/// The passengers of the demo app's sample bookings.
class DemoPassengersRepository implements PassengersRepository {
  const DemoPassengersRepository(this._bookings);

  final BookingsRepository _bookings;

  @override
  Future<PassengersOverview> loadPassengers({DateTime? day}) async {
    final overview = await _bookings.loadBookings(BoraqPeriod.lastYear);
    final range = BoraqPeriod.today.endingOn(day ?? overview.generatedAt);
    final trips = [
      for (final option in await _bookings.loadBookableTrips())
        if (!option.trip.departureAt.isBefore(range.from) &&
            option.trip.departureAt.isBefore(range.to))
          option.trip,
    ];
    return PassengersOverview(
      generatedAt: overview.generatedAt,
      isDemo: true,
      trips: trips,
      passengers: [
        for (final trip in trips)
          ...[
            for (final booking in overview.bookings)
              if (booking.trip.id == trip.id && booking.isActive)
                for (final passenger in booking.passengers)
                  TripPassenger(
                    passenger: passenger,
                    trip: trip,
                    bookingReference: booking.reference,
                    bookingStatus: booking.status,
                  ),
          ]..sort(
            (a, b) =>
                compareSeats(a.passenger.seatNumber, b.passenger.seatNumber),
          ),
      ],
    );
  }
}
