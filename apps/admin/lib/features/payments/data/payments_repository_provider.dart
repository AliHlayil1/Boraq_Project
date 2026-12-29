import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/data/supabase_client_provider.dart';

import '../domain/repositories/payments_repository.dart';
import 'repositories/supabase_payments_repository.dart';

final paymentsRepositoryProvider = Provider<PaymentsRepository>(
  (ref) => SupabasePaymentsRepository(ref.watch(supabaseClientProvider)),
);
