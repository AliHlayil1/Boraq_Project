import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:boraq_shared/app/boraq_app.dart';

import 'app/boraq_router.dart';

import 'package:boraq_shared/app/supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
  runApp(BoraqApp(title: dashboardTitle, router: routerProvider));
}
