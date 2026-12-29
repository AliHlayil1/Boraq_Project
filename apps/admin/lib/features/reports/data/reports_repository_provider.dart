import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/data/supabase_client_provider.dart';

import '../domain/repositories/reports_repository.dart';
import 'repositories/supabase_reports_repository.dart';

final reportsRepositoryProvider = Provider<ReportsRepository>(
  (ref) => SupabaseReportsRepository(ref.watch(supabaseClientProvider)),
);
