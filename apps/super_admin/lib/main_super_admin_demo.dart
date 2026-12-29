import 'package:flutter/widgets.dart';

import 'package:boraq_shared/app/boraq_app.dart';
import 'package:boraq_shared/core/session/admin_session.dart';
import 'package:boraq_shared/features/auth/data/auth_repository_provider.dart';
import 'package:boraq_shared/features/auth/data/repositories/demo_auth_repository.dart';

import 'super_admin/data/demo_platform_repository.dart';
import 'super_admin/data/platform_repository_provider.dart';
import 'super_admin/presentation/super_admin_router.dart';

/// The Super Admin app on sample data, without a server:
/// `flutter run -d chrome -t lib/main_super_admin_demo.dart`.
void main() {
  runApp(
    BoraqApp(
      title: superAdminTitle,
      router: superAdminRouterProvider,
      overrides: [
        authRepositoryProvider.overrideWithValue(
          DemoAuthRepository(
            account: const AdminSession(
              companyName: AdminSession.platformName,
              companyCity: null,
              userName: 'طارق المحمود',
              userEmail: 'superadmin@example.com',
              role: AdminRole.superAdmin,
            ),
          ),
        ),
        platformRepositoryProvider.overrideWithValue(DemoPlatformRepository()),
      ],
    ),
  );
}
