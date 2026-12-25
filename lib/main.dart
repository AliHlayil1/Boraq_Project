import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/boraq_app.dart';
import 'app/supabase_config.dart';
import 'features/auth/data/repositories/supabase_auth_repository.dart';
import 'features/buses/data/repositories/supabase_buses_repository.dart';
import 'features/trips/data/repositories/supabase_trips_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final supabase = await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
  runApp(
    BoraqApp(
      authRepository: SupabaseAuthRepository(supabase.client),
      tripsRepository: SupabaseTripsRepository(supabase.client),
      busesRepository: SupabaseBusesRepository(supabase.client),
    ),
  );
}
