/// The Supabase project the app talks to. Both values are public by design:
/// the database's access rules protect the data. Never put a `service_role` or
/// secret key here. Another project can be chosen with `--dart-define`.
abstract final class SupabaseConfig {
  static const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://csvwbdbpwigsewmprann.supabase.co',
  );
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_7c-UrZuV5e9uAV86JBPugA_Q_1lo_2T',
  );
}
