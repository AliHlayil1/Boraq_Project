import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/data/supabase_client_provider.dart';

import '../domain/repositories/bookings_repository.dart';
import 'repositories/supabase_bookings_repository.dart';

final bookingsRepositoryProvider = Provider<BookingsRepository>(
  (ref) => SupabaseBookingsRepository(ref.watch(supabaseClientProvider)),
);
