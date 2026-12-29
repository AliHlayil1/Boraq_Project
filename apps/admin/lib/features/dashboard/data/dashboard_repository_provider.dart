import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/data/supabase_client_provider.dart';

import '../domain/repositories/dashboard_repository.dart';
import 'repositories/supabase_dashboard_repository.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>(
  (ref) => SupabaseDashboardRepository(ref.watch(supabaseClientProvider)),
);
