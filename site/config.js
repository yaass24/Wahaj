// Public client configuration. The publishable key is designed to be public;
// all data access is enforced by Row Level Security in the database.
// NEVER put the secret / service_role key here.
window.WAHAJ_CONFIG = {
  supabaseUrl: 'https://ibhlhuvlcepxrhoykzzg.supabase.co',
  supabaseAnonKey: 'sb_publishable_1-mm0S2rj3NPT9-H3cyYRw_VOL66RVb',
  // Cloudflare Turnstile SITE key (public). Leave empty to disable the widget.
  // Enable CAPTCHA in Supabase only AFTER this is set and deployed.
  turnstileSiteKey: '0x4AAAAAAGlnk-hZGDuw996V',
  // Google OAuth Web client ID (public). Enables Google's own button so the consent screen shows "Wahaj".
  googleClientId: '372507261435-dhuup87tpqtm8vtlgn7jlchnpltvrmha.apps.googleusercontent.com',
  // Turn on ONLY after adding https://wahaj.pro (and https://wahaj.platformy.workers.dev) to the client's Authorized JavaScript origins.
  useGoogleButton: false,
  // Set to true to show a maintenance screen in the app (no data is changed); redeploy to apply.
  maintenance: false
};
