# Release Readiness — 2026-12-08

## Evidence (actually executed)
- DB/RLS: `tests/db/rls_test.sql` — 85 checks PASS (Postgres 16 + auth/storage shim).
- Browser (mocked Supabase): `tests/e2e/app.mock.cjs` — 24 PASS; 29 PASS with CAPTCHA mode.
- Crawler: `tests/e2e/qa.crawl.cjs` — 118 checks (7 pages × 8 widths 320–1440 × ar/en + links): NO ISSUES.
- Browsers: Chromium only. Firefox / WebKit: **BLOCKED** (not installed in build environment). Real devices: NOT TESTED.
- Real Supabase / PostgREST / Storage / Google integration: **BLOCKED** here; owner smoke-tested login, onboarding, profile, skills on the live site.
- Lighthouse / axe-core: **BLOCKED** (not installed). Accessibility checked by crawler rules only (names, alt, target size) — not a full WCAG audit.

## Navigation audit (implemented screens)
Every screen has an exit (navbar: Explore · Home · Add work · My profile · Settings; logo → landing). Direct URLs work for `?w= ?u= ?me= ?new= ?edit= ?settings=`. Browser Back/Forward handled (popstate). Invalid IDs/usernames → not-found state with a way home.

## Works audit
Implemented: image works (create, validate, upload, publish, view, edit details, delete with confirmation), public/private, report, block creator, open creator profile. Not implemented: video/audio/document/link works, drafts, preview step, image replacement on edit, likes/comments/reposts/bookmarks/share, For You/Following tabs, search.

## Messaging audit
**MISSING** — no inbox, conversations, realtime, privacy settings UI. Approved for the launch scope (BR-21/22) → **blocks public release**.

## Decision
**NOT READY for public launch / store submission.** Ready for continued private testing.
Blocking items: messaging, follow/like/comment/bookmark, search & category browsing, moderator UI, community-guidelines/child-safety/support pages, operator identity in legal pages, real-backend and cross-browser testing.

## 2026-12-09 — Branch `product-completion` (blueprint batches 0013–0020) — NOT deployed
- DB authorization tests: 204 PASS · Browser (mocked backend): 64 PASS + CAPTCHA run · Public crawl: clean · Signed-in crawl (31 routes × 2 roles × 4 widths × ar/en = 248 views): clean · i18n: 489 keys ar/en paired · secret scan clean · unit 12/12.
- Release blockers: owner must run `supabase/patches/2026-12-09-ALL.sql` before merging; native iOS/Android BLOCKED (environment); legal review + operator identity pending; admin MFA (owner).
- Recommendation: GO for web merge after the patch is applied and a live smoke test (sign up, post work, like/comment, message, report) passes on production.

## Update 2026-12-13 (branch feat/art-identity)
Evidence on this branch:
- DB: 254 PASS, including feature switches (each checked for the exact "feature paused" error).
- e2e: 77 PASS, 0 FAIL.
- Signed-in crawl: 264 checks, no issues. Public crawl: no issues. SRI: 3 PASS.
- Demo mode: 25 screens checked at 1440 and 390 with no JS errors and no overflow.

Open items:
- Patches 0024 and 0025 must be run on production Supabase. Until they are, the new admin tabs show a "needs database update" notice.
- Not tested against real Supabase from here.
- Demo data resets on a full page reload; it is kept only during in-app navigation.
