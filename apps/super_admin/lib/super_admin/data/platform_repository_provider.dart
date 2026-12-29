import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/data/supabase_client_provider.dart';

import '../domain/platform_repository.dart';
import 'supabase_platform_repository.dart';

final platformRepositoryProvider = Provider<PlatformRepository>(
  (ref) => SupabasePlatformRepository(ref.watch(supabaseClientProvider)),
);
