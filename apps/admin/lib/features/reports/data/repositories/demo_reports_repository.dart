import 'package:boraq_shared/core/time/boraq_period.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart'
    show BookingTrip;
import 'package:boraq_shared/features/trips/domain/entities/trip.dart'
    show TripStatus;

import '../../domain/entities/company_report.dart';
import '../../domain/repositories/reports_repository.dart';

/// Sample figures for the demo app.
class DemoReportsRepository implements ReportsRepository {
  DemoReportsRepository({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  @override
  Future<CompanyReport> loadReport(BoraqPeriod period) async {
    final now = _clock();
    TripReport trip(
      int number,
      String origin,
      String destination, {
      required int daysAgo,
      required int passengers,
      required int price,
      required int expenses,
      TripStatus status = TripStatus.completed,
    }) => TripReport(
      trip: BookingTrip(
        id: 'trip-$number',
        reference: '#TRP-$number',
        origin: origin,
        destination: destination,
        departureAt: DateTime(now.year, now.month, now.day - daysAgo, 9),
        status: status,
      ),
      bookings: (passengers / 2).ceil(),
      passengers: passengers,
      seats: 44,
      revenueSyp: passengers * price,
      expensesSyp: expenses,
    );
    final from = period.endingOn(now).from;
    return CompanyReport(
      isDemo: true,
      trips: [
        for (final entry in [
          trip(
            398,
            'دمشق',
            'طرطوس',
            daysAgo: 0,
            passengers: 42,
            price: 125000,
            expenses: 1730000,
            status: TripStatus.ongoing,
          ),
          trip(
            391,
            'حلب',
            'حمص',
            daysAgo: 1,
            passengers: 31,
            price: 95000,
            expenses: 1600000,
          ),
          trip(
            388,
            'دمشق',
            'حلب',
            daysAgo: 2,
            passengers: 40,
            price: 150000,
            expenses: 2100000,
          ),
          trip(
            385,
            'دمشق',
            'اللاذقية',
            daysAgo: 3,
            passengers: 0,
            price: 0,
            expenses: 150000,
            status: TripStatus.cancelled,
          ),
          trip(
            372,
            'دمشق',
            'حلب',
            daysAgo: 12,
            passengers: 36,
            price: 150000,
            expenses: 2050000,
          ),
        ])
          if (!entry.trip.departureAt.isBefore(from)) entry,
      ],
    );
  }
}
