/// Supabase client configuration.
///
/// The Project URL and Publishable Key are safe to ship in client apps because
/// access control is enforced by PostgreSQL Row-Level Security (RLS).
/// Never place a `service_role` or `secret` key in client code.
class SupabaseConfig {
  SupabaseConfig._();

  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://igwbccndtxmhqbylhckv.supabase.co',
  );

  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_8qJwriMxWK3z-KGz2Ikbtg_T6DOdBQE',
  );
}
