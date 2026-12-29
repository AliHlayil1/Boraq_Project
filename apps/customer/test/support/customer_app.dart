import 'package:boraq_shared/app/boraq_app.dart';
import 'package:boraq_shared/core/session/admin_session.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_customer/customer/data/customer_data_providers.dart';
import 'package:boraq_customer/customer/data/demo_customer_accounts.dart';
import 'package:boraq_customer/customer/data/demo_customer_repository.dart';
import 'package:boraq_customer/customer/domain/customer_accounts.dart';
import 'package:boraq_customer/customer/domain/customer_trip.dart';
import 'package:boraq_customer/customer/presentation/customer_providers.dart';
import 'package:boraq_customer/customer/presentation/customer_router.dart';
import 'package:boraq_customer/customer/presentation/welcome_screen.dart';
import 'package:boraq_shared/features/auth/data/auth_repository_provider.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking_draft.dart';
import 'package:boraq_shared/features/notifications/data/notifications_repository_provider.dart';
import 'package:boraq_shared/features/notifications/data/repositories/demo_notifications_repository.dart';
import 'package:boraq_shared/features/notifications/domain/repositories/notifications_repository.dart';

import 'package:boraq_test_support/fake_auth_repository.dart';
import 'package:boraq_test_support/design_date.dart';

const customerSession = AdminSession(
  companyName: AdminSession.platformName,
  companyCity: null,
  userName: 'محمد خالد العلي',
  userPhone: '+963933412508',
  userEmail: 'mohammad@example.com',
  role: AdminRole.customer,
);

FakeAuthRepository visitor() =>
    FakeAuthRepository.signedOut()..account = customerSession;

/// Sample trips at the design's date, with failures that can be switched on.
class TestCustomerRepository extends DemoCustomerRepository {
  TestCustomerRepository() : super(clock: () => designDate);

  var isOffline = false;
  BookingRefusal? refusal;

  /// Books this seat for someone else just before the next booking.
  String? takenMeanwhile;
  List<PassengerDraft>? booked;

  void _check() {
    if (isOffline) throw StateError('offline');
    if (refusal case final refusal?) throw BookingRefusedException(refusal);
  }

  @override
  Future<List<CustomerTrip>> searchTrips(TripSearch search) async {
    if (isOffline) throw StateError('offline');
    return super.searchTrips(search);
  }

  @override
  Future<String> createBooking(
    String tripId,
    List<PassengerDraft> passengers,
  ) async {
    _check();
    if (takenMeanwhile case final seat?) {
      takenMeanwhile = null;
      await super.createBooking(tripId, [
        PassengerDraft(
          name: 'x',
          phone: '1',
          nationalId: '1',
          seatNumber: seat,
        ),
      ]);
    }
    booked = passengers;
    return super.createBooking(tripId, passengers);
  }

  @override
  Future<void> payBooking(String bookingId, {required bool succeeds}) async {
    _check();
    return super.payBooking(bookingId, succeeds: succeeds);
  }

  @override
  Future<void> requestCancellation(String bookingId) async {
    _check();
    return super.requestCancellation(bookingId);
  }
}

/// The customer app on fakes.
BoraqApp customerApp({
  FakeAuthRepository? auth,
  TestCustomerRepository? repository,
  CustomerAccounts? accounts,
  WelcomeMemory? welcome,
  NotificationsRepository? notifications,
}) => BoraqApp(
  title: customerTitle,
  router: customerRouterProvider,
  theme: BoraqTheme.mobile,
  loading: const SplashScreen(),
  overrides: [
    authRepositoryProvider.overrideWithValue(
      auth ?? FakeAuthRepository(saved: customerSession),
    ),
    customerRepositoryProvider.overrideWithValue(
      repository ?? TestCustomerRepository(),
    ),
    customerAccountsProvider.overrideWithValue(
      accounts ?? DemoCustomerAccounts(),
    ),
    notificationsRepositoryProvider.overrideWithValue(
      notifications ?? DemoNotificationsRepository(clock: () => designDate),
    ),
    clockProvider.overrideWithValue(() => designDate),
    if (welcome != null) welcomeMemoryProvider.overrideWithValue(welcome),
  ],
);
