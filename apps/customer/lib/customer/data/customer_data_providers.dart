import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/data/supabase_client_provider.dart';

import '../domain/customer_accounts.dart';
import '../domain/customer_repository.dart';
import 'supabase_customer_accounts.dart';
import 'supabase_customer_repository.dart';

final customerRepositoryProvider = Provider<CustomerRepository>(
  (ref) => SupabaseCustomerRepository(ref.watch(supabaseClientProvider)),
);

final customerAccountsProvider = Provider<CustomerAccounts>(
  (ref) => SupabaseCustomerAccounts(ref.watch(supabaseClientProvider)),
);
