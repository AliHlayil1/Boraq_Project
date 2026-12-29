import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/data/supabase_client_provider.dart';

import '../domain/repositories/passengers_repository.dart';
import 'repositories/supabase_passengers_repository.dart';

final passengersRepositoryProvider = Provider<PassengersRepository>(
  (ref) => SupabasePassengersRepository(ref.watch(supabaseClientProvider)),
);
