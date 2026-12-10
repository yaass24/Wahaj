# Deployment — Cloudflare

## Current: static preview on Cloudflare Workers (auto-deploy from GitHub)
`wrangler.jsonc` serves `./site` (design preview + 404 page, security headers in `site/_headers`). Free plan, no paid services.

One-time owner setup:
1. Cloudflare dashboard → **Workers & Pages** → **Create** → **Import a repository** (connect GitHub, select `yaass24/Wahaj`).
2. Production branch: `main`. Build command: *(empty)*. Deploy command: `npx wrangler deploy`.
3. Deploy. Cloudflare gives a `wahaj.<account>.workers.dev` URL.

After that, every push to `main` redeploys automatically. Pull requests get preview builds.

Rollback: Workers & Pages → wahaj → Deployments → pick a previous version → Rollback.

## Later: full app
When `apps/web` (Next.js) exists, switch to the OpenNext Cloudflare adapter (`@opennextjs/cloudflare`), add R2 bindings and secrets (`wrangler secret put`), and keep `site/` only as a fallback.

## Working app (site/app.html) — Supabase from the browser
`site/app.html` is a real, working client: email sign-up/login, Google sign-in, password reset, 18+ onboarding, profile editing, skills, public profile links (`/app.html?u=username`). It talks to Supabase directly with the public anon key; every rule is enforced by RLS (tested in `tests/db/rls_test.sql`). Smoke test with mocked Supabase: `node tests/e2e/app.mock.cjs`.

Owner setup:
1. Create a free project at supabase.com.
2. SQL Editor → paste `supabase/setup.sql` → Run.
3. Project Settings → API: copy **Project URL** and **anon / publishable key** into `site/config.js` (both are public by design; never the service_role key).
4. Authentication → URL Configuration: Site URL = your workers.dev URL; add `https://<your-url>/app.html` to Redirect URLs.
5. Google: Google Cloud Console → OAuth client (Web) with redirect `https://<project>.supabase.co/auth/v1/callback`; paste Client ID/Secret in Supabase → Authentication → Providers → Google.
6. First admin: in SQL Editor run
   `insert into admin_members (user_id, role_id) select id, (select id from admin_roles where name='super_admin') from auth.users where email='YOU@example.com';`

## Edge Function: username login (`supabase/functions/login-username`)
Lets users log in with username + password without exposing emails to the browser.
Deploy (owner, once): Supabase → Edge Functions → Deploy a new function → Via Editor → name `login-username` → paste `index.ts` → **turn OFF "Verify JWT"** (public login endpoint) → Deploy.
It uses SUPABASE_URL / SUPABASE_SERVICE_ROLE_KEY / SUPABASE_ANON_KEY injected by Supabase (never in the repo). CORS allows only https://wahaj.platformy.workers.dev.
Note: Auth rate limits see the function's IP for these logins; keep CAPTCHA enabled (token is forwarded).

