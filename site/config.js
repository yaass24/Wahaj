// Public client configuration. The anon/publishable key is designed to be public;
// all data access is enforced by Row Level Security in the database.
// NEVER put the service_role key here.
window.WAHAJ_CONFIG = {
  supabaseUrl: 'https://YOUR-PROJECT.supabase.co',
  supabaseAnonKey: 'YOUR-PUBLIC-ANON-KEY'
};
