import 'package:flutter/widgets.dart';

import 'package:boraq_shared/app/boraq_app.dart';
import 'package:boraq_shared/core/session/admin_session.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';

import 'customer/data/customer_data_providers.dart';
import 'customer/data/demo_customer_accounts.dart';
import 'customer/data/demo_customer_repository.dart';
import 'customer/presentation/customer_providers.dart';
import 'customer/presentation/customer_router.dart';
import 'customer/presentation/welcome_screen.dart';

import 'package:boraq_shared/features/auth/data/auth_repository_provider.dart';
import 'package:boraq_shared/features/auth/data/repositories/demo_auth_repository.dart';
import 'package:boraq_shared/features/notifications/data/notifications_repository_provider.dart';
import 'package:boraq_shared/features/notifications/data/repositories/demo_notifications_repository.dart';

/// The customer app on sample data, without a server:
/// `flutter run --flavor customer -t lib/main_customer_demo.dart`.
void main() {
  runApp(
    BoraqApp(
      title: customerTitle,
      router: customerRouterProvider,
      theme: BoraqTheme.mobile,
      loading: const SplashScreen(),
      overrides: [
        authRepositoryProvider.overrideWithValue(
          DemoAuthRepository(
            account: const AdminSession(
              companyName: AdminSession.platformName,
              companyCity: null,
              userName: 'محمد خالد العلي',
              userPhone: '+963933412508',
              userEmail: 'mohammad@example.com',
              role: AdminRole.customer,
            ),
          ),
        ),
        customerRepositoryProvider.overrideWithValue(DemoCustomerRepository()),
        customerAccountsProvider.overrideWithValue(DemoCustomerAccounts()),
        notificationsRepositoryProvider.overrideWithValue(
          DemoNotificationsRepository(),
        ),
        // The samples are around the time of the device.
        clockProvider.overrideWithValue(DateTime.now),
        welcomeMemoryProvider.overrideWithValue(
          WelcomeMemory(isSeen: false, markSeen: () async {}),
        ),
      ],
    ),
  );
}
