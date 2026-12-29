import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/data/supabase_client_provider.dart';

import '../domain/repositories/drivers_repository.dart';
import 'repositories/supabase_drivers_repository.dart';

final driversRepositoryProvider = Provider<DriversRepository>(
  (ref) => SupabaseDriversRepository(ref.watch(supabaseClientProvider)),
);
