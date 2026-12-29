import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/data/supabase_client_provider.dart';

import '../domain/repositories/staff_repository.dart';
import 'repositories/supabase_staff_repository.dart';

final staffRepositoryProvider = Provider<StaffRepository>(
  (ref) => SupabaseStaffRepository(ref.watch(supabaseClientProvider)),
);
