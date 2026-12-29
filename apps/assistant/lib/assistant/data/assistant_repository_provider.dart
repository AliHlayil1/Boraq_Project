import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/data/supabase_client_provider.dart';

import '../domain/assistant_repository.dart';
import 'supabase_assistant_repository.dart';

final assistantRepositoryProvider = Provider<AssistantRepository>(
  (ref) => SupabaseAssistantRepository(ref.watch(supabaseClientProvider)),
);
