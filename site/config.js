// Public client configuration. The publishable key is designed to be public;
// all data access is enforced by Row Level Security in the database.
// NEVER put the secret / service_role key here.
window.WAHAJ_CONFIG = {
  supabaseUrl: 'https://ibhlhuvlcepxrhoykzzg.supabase.co',
  supabaseAnonKey: 'sb_publishable_1-mm0S2rj3NPT9-H3cyYRw_VOL66RVb',
  // Cloudflare Turnstile SITE key (public). Leave empty to disable the widget.
  // Enable CAPTCHA in Supabase only AFTER this is set and deployed.
  turnstileSiteKey: ''
};
