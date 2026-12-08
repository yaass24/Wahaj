# Security

## Audit — 2026-12-08 (expert review + automated tests; not a third-party penetration test)

| # | Area | Finding | Severity | Status |
|---|---|---|---|---|
| 1 | Database | RLS enabled on every public table | — | Verified (query) |
| 2 | Database | Public could read private profile fields (status, age-confirmation time, onboarding, locale) | Medium | **Fixed** (0005: column grants + owner-only `get_my_account()`) |
| 3 | Database | Anyone could probe whether two users blocked each other via `is_blocked_between()` | Medium | **Fixed** (0005: execute revoked) |
| 4 | Database | Trigger functions executable by clients (harmless, hygiene) | Low | **Fixed** |
| 5 | Database | All security-definer functions pin `search_path` | — | Verified |
| 6 | Web | XSS: all user content escaped before rendering | — | Verified (code review) |
| 7 | Web | App page allowed inline scripts in CSP | Medium | **Fixed**: app script externalized, strict CSP on /app (injected inline handler blocked in test) |
| 8 | Web | Landing page CSP still allows inline script (static page, no user data) | Low | Open |
| 9 | Web | Supabase JS loaded from CDN without version pin / SRI (supply chain) | Low–Medium | Open — self-host once the build pipeline exists |
| 10 | Repo | No secrets in files or git history; only the public publishable key is committed (by design) | — | Verified |
| 11 | Auth | Password reset and sign-up do not reveal whether an email exists | — | Verified (code) |
| 12 | Auth | Bot sign-ups / credential stuffing | Medium | **Implemented** Cloudflare Turnstile on sign-up, login, password reset; token verified server-side by Supabase Auth. Tested with mocked Turnstile (16 checks). Active once owner sets site key + enables CAPTCHA in Supabase |
| 13 | Headers | HSTS, nosniff, X-Frame-Options DENY, frame-ancestors none, Referrer-Policy, Permissions-Policy | — | Configured |

Tests: `tests/db/rls_test.sql` (34 checks, all pass on Postgres 16) · `tests/e2e/app.mock.cjs` (11 checks with mocked Supabase).
Not tested here: the live Supabase project and live Cloudflare site (no network access from the build environment).

## Owner actions on the live Supabase project
1. SQL Editor → run `supabase/patches/2026-12-08-security-hardening.sql` once.
2. Authentication → Providers → Email: keep **Confirm email** ON; set **Minimum password length** to 8.
3. Advisors → **Security Advisor**: run and review (should report no RLS issues).
4. Bot protection, in this order: (a) Cloudflare → Turnstile → add widget for wahaj.platformy.workers.dev, Managed mode; (b) put the **site key** in `site/config.js` → deploy; (c) Supabase → Authentication → Attack Protection → enable CAPTCHA, provider Turnstile, paste the **secret key**. Doing (c) before (b) would block all logins.

## Rules
Never ship the secret/service_role key to web or mobile. Never trust client-supplied roles. Report vulnerabilities privately to the owner.
