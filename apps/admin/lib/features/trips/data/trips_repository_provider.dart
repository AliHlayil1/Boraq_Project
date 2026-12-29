import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/data/supabase_client_provider.dart';

import '../domain/repositories/trips_repository.dart';
import 'repositories/supabase_trips_repository.dart';

final tripsRepositoryProvider = Provider<TripsRepository>(
  (ref) => SupabaseTripsRepository(ref.watch(supabaseClientProvider)),
);
