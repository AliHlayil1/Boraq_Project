import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/data/supabase_client_provider.dart';

import '../domain/repositories/expenses_repository.dart';
import 'repositories/supabase_expenses_repository.dart';

final expensesRepositoryProvider = Provider<ExpensesRepository>(
  (ref) => SupabaseExpensesRepository(ref.watch(supabaseClientProvider)),
);
