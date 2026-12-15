// WAHAJ — username + password login (Supabase Edge Function, Deno).
// The email address never leaves the server. Same generic error for unknown username or wrong
// password (no account enumeration). Captcha token is forwarded so Supabase Auth still enforces it.
// Deploy with "Verify JWT" OFF (public login endpoint). Uses env vars Supabase injects automatically.
import { createClient } from 'jsr:@supabase/supabase-js@2';

const ALLOWED_ORIGINS = new Set(['https://wahaj.pro', 'https://www.wahaj.pro', 'https://wahaj.platformy.workers.dev']);
const USERNAME_RE = /^[a-z0-9_]{3,30}$/;
const GENERIC = { error: 'Invalid login credentials' };

function cors(origin: string | null) {
  const h: Record<string, string> = { 'Vary': 'Origin', 'Content-Type': 'application/json', 'Cache-Control': 'no-store' };
  if (origin && ALLOWED_ORIGINS.has(origin)) {
    h['Access-Control-Allow-Origin'] = origin;
    h['Access-Control-Allow-Headers'] = 'authorization, apikey, content-type, x-client-info';
    h['Access-Control-Allow-Methods'] = 'POST, OPTIONS';
  }
  return h;
}
const reply = (body: unknown, status: number, origin: string | null) => new Response(JSON.stringify(body), { status, headers: cors(origin) });
const sleep = (ms: number) => new Promise(r => setTimeout(r, ms));
const sha256 = async (v: string) => Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode('wahaj-login:' + v)))).map(b => b.toString(16).padStart(2, '0')).join('');
const WINDOW_MS = 15 * 60 * 1000, MAX_PER_USERNAME = 10, MAX_PER_IP = 50;

Deno.serve(async (req) => {
  const origin = req.headers.get('origin');
  if (req.method === 'OPTIONS') return new Response(null, { status: 204, headers: cors(origin) });
  if (req.method !== 'POST') return reply({ error: 'Method not allowed' }, 405, origin);
  const started = Date.now();
  const fail = async () => { await sleep(Math.max(0, 600 - (Date.now() - started))); return reply(GENERIC, 400, origin); }; // uniform timing

  let body: { username?: unknown; password?: unknown; captchaToken?: unknown };
  try { body = await req.json(); } catch { return fail(); }
  const username = typeof body.username === 'string' ? body.username.trim().toLowerCase() : '';
  const password = typeof body.password === 'string' ? body.password : '';
  const captchaToken = typeof body.captchaToken === 'string' && body.captchaToken.length < 4096 ? body.captchaToken : undefined;
  if (!USERNAME_RE.test(username) || password.length < 1 || password.length > 200) return fail();

  const url = Deno.env.get('SUPABASE_URL')!;
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY') ?? Deno.env.get('SUPABASE_PUBLISHABLE_KEY')!;
  const admin = createClient(url, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });

  // Throttle per username and per client IP (hashed; no raw IPs or usernames stored).
  const ip = req.headers.get('cf-connecting-ip') || (req.headers.get('x-forwarded-for') || '').split(',')[0].trim() || 'unknown';
  const [kUser, kIp] = await Promise.all([sha256('u:' + username), sha256('ip:' + ip)]);
  const since = new Date(Date.now() - WINDOW_MS).toISOString();
  const [{ count: cu }, { count: ci }] = await Promise.all([
    admin.from('login_attempts').select('id', { count: 'exact', head: true }).eq('key_hash', kUser).gte('created_at', since),
    admin.from('login_attempts').select('id', { count: 'exact', head: true }).eq('key_hash', kIp).gte('created_at', since)]);
  if ((cu ?? 0) >= MAX_PER_USERNAME || (ci ?? 0) >= MAX_PER_IP) {
    console.warn(JSON.stringify({ event: 'login_throttled', by: (cu ?? 0) >= MAX_PER_USERNAME ? 'username' : 'ip' })); // no PII
    await sleep(600); return reply({ error: 'Too many attempts, please try again later' }, 429, origin);
  }
  const recordFailure = () => admin.from('login_attempts').insert([{ key_hash: kUser }, { key_hash: kIp }]);

  const { data: profile } = await admin.from('profiles').select('id, status').eq('username', username).maybeSingle();
  let email: string | undefined;
  if (profile && profile.status !== 'suspended') { const { data: u } = await admin.auth.admin.getUserById(profile.id); email = u?.user?.email; }
  // Unknown usernames still go through Supabase Auth with a non-existent address, so captcha checks, timing and
  // error messages are identical for existing and non-existing accounts (no username enumeration oracle).
  const loginEmail = email ?? `no-account-${crypto.randomUUID()}@invalid.example`;

  const pub = createClient(url, anonKey, { auth: { persistSession: false, autoRefreshToken: false } });
  const { data, error } = await pub.auth.signInWithPassword({ email: loginEmail, password, options: captchaToken ? { captchaToken } : undefined });
  if (error || !data.session || !email) {
    const m = (error?.message || '').toLowerCase();
    if (m.includes('captcha')) return reply({ error: 'captcha verification failed' }, 400, origin);
    await recordFailure();
    if (email && m.includes('email not confirmed')) return reply({ error: 'Email not confirmed' }, 400, origin);
    console.warn(JSON.stringify({ event: 'login_failed' })); // no username, email or IP in logs
    return fail();
  }
  await admin.from('login_attempts').delete().eq('key_hash', kUser);
  return reply({ access_token: data.session.access_token, refresh_token: data.session.refresh_token }, 200, origin);
});
