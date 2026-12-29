import 'package:boraq_shared/app/boraq_app.dart';
import 'package:boraq_shared/core/session/admin_session.dart';
import 'package:boraq_shared/features/auth/data/auth_repository_provider.dart';
import 'package:boraq_super_admin/super_admin/data/demo_platform_repository.dart';
import 'package:boraq_super_admin/super_admin/data/platform_repository_provider.dart';
import 'package:boraq_super_admin/super_admin/domain/company.dart';
import 'package:boraq_super_admin/super_admin/domain/platform_repository.dart';
import 'package:boraq_super_admin/super_admin/presentation/super_admin_router.dart';

import 'package:boraq_test_support/fake_auth_repository.dart';

const superAdminSession = AdminSession(
  companyName: AdminSession.platformName,
  companyCity: null,
  userName: 'طارق المحمود',
  userEmail: 'super@example.com',
  role: AdminRole.superAdmin,
);

/// Demo companies, with failures that can be switched on.
class TestPlatformRepository extends DemoPlatformRepository {
  var isOffline = false;
  var isEmpty = false;
  PlatformRefusal? refusal;

  void _check() {
    if (refusal case final refusal?) throw PlatformRefusedException(refusal);
  }

  @override
  Future<Platform> loadPlatform() async {
    if (isOffline) throw StateError('offline');
    if (isEmpty) return const Platform(isDemo: true, companies: [], admins: []);
    return super.loadPlatform();
  }

  @override
  Future<void> addCompany(CompanyDetails details, NewCompanyAdmin admin) async {
    _check();
    return super.addCompany(details, admin);
  }

  @override
  Future<bool> deactivateCompany(String companyId) async {
    _check();
    return super.deactivateCompany(companyId);
  }
}

/// The Super Admin app on fakes.
BoraqApp superAdminApp({
  FakeAuthRepository? auth,
  PlatformRepository? repository,
}) => BoraqApp(
  title: superAdminTitle,
  router: superAdminRouterProvider,
  overrides: [
    authRepositoryProvider.overrideWithValue(
      auth ?? FakeAuthRepository(saved: superAdminSession),
    ),
    platformRepositoryProvider.overrideWithValue(
      repository ?? TestPlatformRepository(),
    ),
  ],
);
