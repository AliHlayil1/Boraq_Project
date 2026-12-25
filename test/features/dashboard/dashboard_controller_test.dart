import 'package:boraq_project/features/dashboard/domain/entities/dashboard_snapshot.dart';
import 'package:boraq_project/features/dashboard/domain/use_cases/load_dashboard.dart';
import 'package:boraq_project/features/dashboard/presentation/dashboard_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_dashboard_repository.dart';

void main() {
  Future<DashboardController> loaded() async {
    final controller = DashboardController(LoadDashboard(designRepository()));
    addTearDown(controller.dispose);
    await controller.load();
    return controller;
  }

  List<String> references(DashboardController controller) =>
      controller.visibleBookings.map((b) => b.reference).toList();

  test('recovers from a failed load when retried', () async {
    final controller = DashboardController(
      LoadDashboard(FlakyDashboardRepository()),
    );
    addTearDown(controller.dispose);

    await controller.load();
    expect(controller.status, DashboardStatus.failure);

    await controller.load();
    expect(controller.status, DashboardStatus.ready);
    expect(controller.snapshot, isNotNull);
  });

  test('does not notify after being disposed mid-load', () async {
    final controller = DashboardController(LoadDashboard(designRepository()));
    final pending = controller.load();
    controller.dispose();
    await pending;
  });

  test('filters bookings by status', () async {
    final controller = await loaded();
    expect(controller.visibleBookings, hasLength(5));

    controller.filterByStatus(BookingStatus.pending);
    expect(references(controller), ['#BRQ-9420']);

    controller.filterByStatus(null);
    expect(controller.visibleBookings, hasLength(5));
  });

  test('search matches customer, route and reference, any case', () async {
    final controller = await loaded();

    controller.search('  brq-9419 ');
    expect(references(controller), ['#BRQ-9419']);

    controller.search('الخوري');
    expect(references(controller), ['#BRQ-9417']);

    controller.search('حلب');
    expect(references(controller), ['#BRQ-9421', '#BRQ-9417']);
  });

  test('search and status filter combine', () async {
    final controller = await loaded();
    controller
      ..search('حلب')
      ..filterByStatus(BookingStatus.cancelled);
    expect(references(controller), ['#BRQ-9417']);
  });

  test('switching period changes the chart statistics', () async {
    final controller = await loaded();
    expect(controller.tripStatistics.total, 270);

    controller.selectPeriod(StatisticsPeriod.last30Days);
    expect(controller.tripStatistics.total, 1120);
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

  test('the seven-day series ends on the current weekday', () async {
    final controller = await loaded();
    expect(controller.tripStatistics.days.last.weekday, DateTime.friday);
  });
}
