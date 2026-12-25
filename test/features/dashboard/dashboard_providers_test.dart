import 'package:boraq_project/core/navigation/admin_destination.dart';
import 'package:boraq_project/core/navigation/search_query.dart';
import 'package:boraq_project/features/dashboard/data/dashboard_repository_provider.dart';
import 'package:boraq_project/features/dashboard/domain/entities/dashboard_snapshot.dart';
import 'package:boraq_project/features/dashboard/presentation/dashboard_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_dashboard_repository.dart';

void main() {
  late ProviderContainer container;
  setUp(() async {
    container = ProviderContainer.test(
      overrides: [
        dashboardRepositoryProvider.overrideWithValue(designRepository()),
      ],
    );
    container.listen(visibleBookingsProvider, (_, _) {});
    await container.read(dashboardProvider.future);
  });

  List<String> references() => container
      .read(visibleBookingsProvider)
      .map((booking) => booking.reference)
      .toList();
  void show(BookingStatus? status) =>
      container.read(bookingStatusFilterProvider.notifier).show(status);
  void search(String query) => container
      .read(searchQueryProvider(AdminDestination.dashboard).notifier)
      .change(query);

  test('filters bookings by status', () {
    expect(references(), hasLength(5));
    show(BookingStatus.pending);
    expect(references(), ['#BRQ-9420']);
    show(null);
    expect(references(), hasLength(5));
  });

  test('search matches customer, route and reference, any case', () {
    search('  brq-9419 ');
    expect(references(), ['#BRQ-9419']);
    search('الخوري');
    expect(references(), ['#BRQ-9417']);
    search('حلب');
    expect(references(), ['#BRQ-9421', '#BRQ-9417']);
  });

  test('search and status filter combine', () {
    search('حلب');
    show(BookingStatus.cancelled);
    expect(references(), ['#BRQ-9417']);
  });

  test('statistics know their peak, and an empty week has none', () {
    const statistics = TripStatistics([
      DailyTripCount(weekday: DateTime.saturday, count: 3),
      DailyTripCount(weekday: DateTime.sunday, count: 9),
    ]);
    expect(statistics.peakCount, 9);
    expect(statistics.isPeak(statistics.days.last), isTrue);
    expect(statistics.isPeak(statistics.days.first), isFalse);

    const idle = TripStatistics([
      DailyTripCount(weekday: DateTime.saturday, count: 0),
    ]);
    expect(idle.isPeak(idle.days.single), isFalse);
  });

  test('the seven-day series ends on the current weekday', () {
    final snapshot = container.read(dashboardProvider).requireValue;
    final week = snapshot.tripStatistics[StatisticsPeriod.last7Days]!;
    expect(week.days.last.weekday, DateTime.friday);
  });
}
