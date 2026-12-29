import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/data/supabase_client_provider.dart';

import '../domain/repositories/buses_repository.dart';
import 'repositories/supabase_buses_repository.dart';

final busesRepositoryProvider = Provider<BusesRepository>(
  (ref) => SupabaseBusesRepository(ref.watch(supabaseClientProvider)),
);
