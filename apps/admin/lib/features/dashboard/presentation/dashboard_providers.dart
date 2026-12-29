import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/navigation/admin_destination.dart';
import 'package:boraq_shared/core/navigation/search_query.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart'
    show BookingStatus;

import '../data/dashboard_repository_provider.dart';
import '../domain/entities/dashboard_snapshot.dart';
import '../domain/use_cases/load_dashboard.dart';

final dashboardProvider = FutureProvider.autoDispose<DashboardSnapshot>(
  (ref) => LoadDashboard(ref.watch(dashboardRepositoryProvider))(),
);

/// The period of the trips chart.
final chartPeriodProvider =
    NotifierProvider.autoDispose<ChartPeriod, StatisticsPeriod>(
      ChartPeriod.new,
    );

class ChartPeriod extends Notifier<StatisticsPeriod> {
  @override
  StatisticsPeriod build() => StatisticsPeriod.last7Days;

  void show(StatisticsPeriod period) => state = period;
}

/// The booking status shown in the table, or null for all of them.
final bookingStatusFilterProvider =
    NotifierProvider.autoDispose<BookingStatusFilter, BookingStatus?>(
      BookingStatusFilter.new,
    );

class BookingStatusFilter extends Notifier<BookingStatus?> {
  @override
  BookingStatus? build() => null;

  void show(BookingStatus? status) => state = status;
}

/// The recent bookings left by the filter and the search.
final visibleBookingsProvider = Provider.autoDispose<List<RecentBooking>>((
  ref,
) {
  final snapshot = ref.watch(dashboardProvider).value;
  final status = ref.watch(bookingStatusFilterProvider);
  final query = ref.watch(searchQueryProvider(AdminDestination.dashboard));
  return [
    for (final booking in snapshot?.recentBookings ?? const <RecentBooking>[])
      if ((status == null || booking.status == status) &&
          booking.matches(query))
        booking,
  ];
});
