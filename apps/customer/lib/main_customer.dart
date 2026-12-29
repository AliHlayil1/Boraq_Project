import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:boraq_shared/app/boraq_app.dart';
import 'package:boraq_shared/app/supabase_config.dart';
import 'package:boraq_shared/core/data/supabase_client_provider.dart';
import 'package:boraq_shared/core/session/admin_session.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';

import 'customer/presentation/customer_providers.dart';
import 'customer/presentation/customer_router.dart';
import 'customer/presentation/welcome_screen.dart';

import 'package:boraq_shared/features/auth/data/auth_repository_provider.dart';
import 'package:boraq_shared/features/auth/data/repositories/supabase_auth_repository.dart';

const _welcomeSeen = 'welcome_seen';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
  runApp(
    BoraqApp(
      title: customerTitle,
      router: customerRouterProvider,
      theme: BoraqTheme.mobile,
      loading: const SplashScreen(),
      overrides: [
        authRepositoryProvider.overrideWith(
          (ref) => SupabaseAuthRepository(
            ref.watch(supabaseClientProvider),
            roles: const {AdminRole.customer},
          ),
        ),
        welcomeMemoryProvider.overrideWithValue(
          WelcomeMemory(
            isSeen: preferences.getBool(_welcomeSeen) ?? false,
            markSeen: () => preferences.setBool(_welcomeSeen, true),
          ),
        ),
      ],
    ),
  );
}
