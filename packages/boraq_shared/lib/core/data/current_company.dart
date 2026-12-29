import 'package:supabase_flutter/supabase_flutter.dart';

/// The signed-in user's company, needed when adding its records. The access
/// rules refuse any other value.
Future<String> currentCompanyId(SupabaseClient client) async {
  final profile = await client
      .from('profiles')
      .select('company_id')
      .eq('id', client.auth.currentUser!.id)
      .single();
  return profile['company_id'] as String;
}
