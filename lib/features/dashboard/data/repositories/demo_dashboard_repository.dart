import '../../domain/entities/dashboard_snapshot.dart';
import '../../domain/repositories/dashboard_repository.dart';

/// Serves sample data until the Supabase implementation replaces it.
class DemoDashboardRepository implements DashboardRepository {
  DemoDashboardRepository({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  @override
  Future<DashboardSnapshot> loadDashboard() async {
    final now = _clock();
    DateTime at(int hour, [int minute = 0]) =>
        DateTime(now.year, now.month, now.day, hour, minute);

    return DashboardSnapshot(
      generatedAt: now,
      isDemo: true,
      summary: const DashboardSummary(
        tripsToday: 42,
        tripsChange: 8,
        activeTrips: 14,
        bookings: 318,
        bookingsChange: 14,
        passengers: 1245,
        occupancyPercent: 86,
        revenueSyp: 18450000,
        revenueChange: 9.5,
        expensesSyp: 4820000,
        availableBuses: 19,
        totalBuses: 34,
      ),
      tripStatistics: {
        StatisticsPeriod.last7Days: _statistics(
          [34, 38, 36, 40, 35, 45, 42],
          // Seven consecutive days ending today.
          firstWeekday: now.weekday % 7 + 1,
        ),
        StatisticsPeriod.last30Days: _statistics([
          148,
          162,
          155,
          160,
          152,
          185,
          158,
        ]),
        StatisticsPeriod.currentMonth: _statistics([
          124,
          136,
          128,
          132,
          129,
          154,
          137,
        ]),
      },
      activities: [
        DashboardActivity(
          kind: ActivityKind.bookingReceived,
          title: 'تم استلام حجز جديد',
          detail: 'حجز #BRQ-9421 لثلاثة مسافرين (دمشق – حلب)',
          occurredAt: at(13, 45),
        ),
        DashboardActivity(
          kind: ActivityKind.bookingConfirmed,
          title: 'تم تأكيد حجز',
          detail: 'تأكيد الحجز #BRQ-9418 بقيمة 250,000 ل.س',
          occurredAt: at(13, 18),
        ),
        DashboardActivity(
          kind: ActivityKind.tripAdded,
          title: 'تمت إضافة رحلة جديدة',
          detail: 'انطلاق إضافي دمشق – اللاذقية الساعة 18:30',
          occurredAt: at(12, 30),
        ),
        DashboardActivity(
          kind: ActivityKind.payment,
          title: 'تم استلام دفعة',
          detail: 'تحصيل مبلغ 150,000 ل.س في مكتب كراج حمص',
          occurredAt: at(11, 50),
        ),
        DashboardActivity(
          kind: ActivityKind.bus,
          title: 'تم تحديث بيانات حافلة',
          detail: 'تحديث سجل الفحص الفني للحافلة 308-ح',
          occurredAt: at(10, 15),
        ),
      ],
      recentBookings: [
        RecentBooking(
          reference: '#BRQ-9421',
          customer: 'طارق العلي',
          origin: 'دمشق',
          destination: 'حلب',
          departureAt: at(14, 30),
          passengerCount: 3,
          amountSyp: 450000,
          status: BookingStatus.confirmed,
        ),
        RecentBooking(
          reference: '#BRQ-9420',
          customer: 'ريم السالم',
          origin: 'حمص',
          destination: 'اللاذقية',
          departureAt: at(15, 15),
          passengerCount: 1,
          amountSyp: 150000,
          status: BookingStatus.pending,
        ),
        RecentBooking(
          reference: '#BRQ-9419',
          customer: 'وسيم حمزة',
          origin: 'دمشق',
          destination: 'طرطوس',
          departureAt: at(16),
          passengerCount: 2,
          amountSyp: 250000,
          status: BookingStatus.confirmed,
        ),
        RecentBooking(
          reference: '#BRQ-9417',
          customer: 'لينا الخوري',
          origin: 'حلب',
          destination: 'حماة',
          departureAt: at(17),
          passengerCount: 2,
          amountSyp: 180000,
          status: BookingStatus.cancelled,
        ),
        RecentBooking(
          reference: '#BRQ-9416',
          customer: 'فادي بركات',
          origin: 'دمشق',
          destination: 'إدلب',
          departureAt: at(17, 45),
          passengerCount: 4,
          amountSyp: 480000,
          status: BookingStatus.confirmed,
        ),
      ],
      upcomingTrips: [
        UpcomingTrip(
          origin: 'دمشق',
          destination: 'حلب',
          departureAt: at(14, 30),
          busPlate: '204-د',
          driver: 'خالد المحمد',
          availableSeats: 6,
          status: TripStatus.boarding,
        ),
        UpcomingTrip(
          origin: 'حمص',
          destination: 'اللاذقية',
          departureAt: at(15, 15),
          busPlate: '118-ح',
          driver: 'ماهر الصباغ',
          availableSeats: 14,
          status: TripStatus.onTime,
        ),
        UpcomingTrip(
          origin: 'دمشق',
          destination: 'طرطوس',
          departureAt: at(16),
          busPlate: '402-د',
          driver: 'باسل ديب',
          availableSeats: 11,
          status: TripStatus.onTime,
        ),
        UpcomingTrip(
          origin: 'حماة',
          destination: 'إدلب',
          departureAt: at(17, 45),
          busPlate: '308-ح',
          driver: 'عماد الدين حسن',
          availableSeats: 18,
          status: TripStatus.scheduled,
        ),
      ],
    );
  }

  static TripStatistics _statistics(
    List<int> counts, {
    int firstWeekday = DateTime.saturday,
  }) {
    return TripStatistics([
      for (final (index, count) in counts.indexed)
        DailyTripCount(
          weekday: (firstWeekday - 1 + index) % 7 + 1,
          count: count,
        ),
    ]);
  }
}
