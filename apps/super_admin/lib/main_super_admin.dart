import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:boraq_shared/app/boraq_app.dart';
import 'package:boraq_shared/app/supabase_config.dart';
import 'package:boraq_shared/core/data/supabase_client_provider.dart';
import 'package:boraq_shared/core/session/admin_session.dart';
import 'package:boraq_shared/features/auth/data/auth_repository_provider.dart';
import 'package:boraq_shared/features/auth/data/repositories/supabase_auth_repository.dart';
import 'super_admin/presentation/super_admin_router.dart';

/// The web app of the Super Admin:
/// `flutter run -d chrome -t lib/main_super_admin.dart`.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
  runApp(
    BoraqApp(
      title: superAdminTitle,
      router: superAdminRouterProvider,
      overrides: [
        authRepositoryProvider.overrideWith(
          (ref) => SupabaseAuthRepository(
            ref.watch(supabaseClientProvider),
            roles: const {AdminRole.superAdmin},
          ),
        ),
      ],
    ),
  );
}
