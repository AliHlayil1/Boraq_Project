import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/boraq_app.dart';
import 'app/supabase_config.dart';
import 'assistant/presentation/assistant_router.dart';
import 'core/data/supabase_client_provider.dart';
import 'core/session/admin_session.dart';
import 'core/theme/boraq_theme.dart';
import 'features/auth/data/auth_repository_provider.dart';
import 'features/auth/data/repositories/supabase_auth_repository.dart';

/// The Android app of the assistants:
/// `flutter run -t lib/main_assistant.dart`.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
  runApp(
    BoraqApp(
      title: assistantTitle,
      router: assistantRouterProvider,
      theme: BoraqTheme.mobile,
      overrides: [
        authRepositoryProvider.overrideWith(
          (ref) => SupabaseAuthRepository(
            ref.watch(supabaseClientProvider),
            roles: const {AdminRole.assistant},
          ),
        ),
      ],
    ),
  );
}
