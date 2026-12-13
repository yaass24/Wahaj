# WAHAJ Implementation Tracker (blueprint 2026-12-09)
Status: PASS (test evidence) · PARTIAL · MISSING · BLOCKED. Evidence: DB=tests/db/rls_test.sql (Postgres16+shim), E2E=tests/e2e/app.mock.cjs (Playwright, mocked client), CRAWL=tests/e2e/qa.crawl.cjs.
Branch: product-completion. main = production: no merge without owner approval.

## Done (PASS)
1.01 landing · 1.04 email/Google/username login (web) · 1.05 reset · 1.06 age/terms server-enforced · 1.09 legal pages (drafts) · 2.17 inbox · 2.18 conversation (realtime, retry, idempotent, block) · 2.22 settings (message perms, blocked, language) · 2.23 delete account (re-auth) · 4.07 reports queue · 4.08 work moderation + append-only log · 5.01 states

## Current batch
- [x] 2.12 like/comment/share/bookmark/report-comment · 2.13 boards + saved · 1.03 guest return-to-destination · 2.19 like/comment notifications · 4.08 comment moderation — PASS: DB 147 (0013 section), E2E 35 (+CAPTCHA run), CRAWL clean. Files: migration 20261209000100, site/app.js (workInteractions, vSaved, vBoard, consumeNext), app.html CSS, tests.

- [x] 2.07 skill suggestion UI · 2.15 per-skill verification (private evidence bucket, one open request, cancel) · 4.05 verification queue · 4.06 suggestion review → creates/merges skill (live counts) · admin tabs gated by server permissions · verification/suggestion notifications — PASS: DB 159, E2E 40. Migration 20261209000200; patch 2026-12-09-verification.sql.

- [x] 1.08/3.01–3.03 company profile + verification (private docs) · 3.07/3.08 opportunities create/edit/close/delete-draft, verified-only publishing · 3.09 applicants + status · 2.20 browse/filter/apply (no duplicates, deadline, block) · 2.21 my applications + withdraw · 4.04 company queue · 4.09 opportunity removal · application/verification notifications — PASS: DB 174, E2E 47 (+CAPTCHA), CRAWL. Migration 20261209000300; patch 2026-12-09-companies.sql.

- [x] 4.03 users search + suspend/restore · 4.11 roles (admin_set_role: no self-change, audited, least privilege, suspended admins lose access) · 4.12 audit viewer · 2.14 followers/following lists — PASS: DB 183, E2E 50. Migration 20261209000400; patch 2026-12-09-admin-portal.sql.

- [x] 2.11 drafts (owner-only until published; DB) · 2.08 links (https only) + achievements/certificates · 1.07/2.04 location (public toggle), languages, interests · 2.02 categories browse/follow + category pages · 2.01 For You uses interests/followed categories with fallback · 2.22 password change — PASS: DB 186, E2E 55 (+CAPTCHA), CRAWL. Migration 20261209000500; patch 2026-12-09-drafts.sql.

- [x] 2.10 text + link works (https only; image as before) · 2.05 cover image (≤1 MB, own folder) · 3.04 talent discovery (skill, verified-only, blocks respected) · 3.05 saved candidates (private) — PASS: DB 193, E2E 59 (+CAPTCHA), CRAWL. Migration 20261209000600; patch 2026-12-09-media-talent.sql. Video/audio/document uploads: DECISION NEEDED (free-tier storage + moderation); link works cover them for now.

- [x] 2.16 recommendations & reviews: prior dealings required (conversation or application), talent consent, one per request, no edits, talent can hide, reportable, admin removal, notifications — PASS: DB 201, E2E 60. Migration 20261209000700; patch 2026-12-09-reviews.sql.

- [x] 2.19 notification preferences (follows/likes/comments; decisions always delivered) · 2.06 profile templates (classic/minimal/creative/professional) · 2.09 own-works filter (all/published/drafts/private) · 1.10/5.03 offline banner + session-expired message — PASS: DB 204, E2E 64 (+CAPTCHA), CRAWL. Migration 20261209000800.
- Owner patch: `supabase/patches/2026-12-09-ALL.sql` (0013→0020), verified twice on a DB at 0012.

- [x] QA hardening: signed-in crawler (`tests/e2e/qa.app.crawl.cjs`, 248 views: overflow, JS errors, names, 44px targets, raw keys, exit path, dir) clean · i18n checker (`scripts/check-i18n.mjs`) · both added to `scripts/security-check.sh` · QA docs updated (S30–S42, D12–D16).

- [x] 1.10 maintenance screen: `maintenance: true` in site/config.js (redeploy) — verified renders (ar) with back + support link.

- [x] 2026-12-10 RC: admin MFA (aal2 in DB), reposts, video/audio/PDF works with progress/cancel, suspended screen, company onboarding prompt, admin stats/security events/categories — PASS: DB 223, e2e 77, crawl 264 views. Final docs: docs/final/.

## Remaining (ordered)
video/audio/document uploads (DECISION: storage cost/moderation) · native iOS/Android (BLOCKED) · Apple sign-in (BLOCKED) · admin MFA enforcement (owner enables Supabase MFA) · push notifications (BLOCKED: native + credentials)

## Blockers
- Native iOS/Android (Expo): environment has no package installs and no macOS/Xcode → needs new environment + owner developer accounts.
- Admin MFA: owner must enable Supabase MFA. Apple sign-in: Apple Developer account. Legal identity/support email: owner.
- Design: blueprint §06 = burgundy primary/#171717 text; owner chose navy primary in chat (kept; awaiting confirmation).

## Log
- 2026-12-09 batch 1 (work interactions) done; patch supabase/patches/2026-12-09-work-interactions.sql (owner must run).
- 2026-12-09 tracker created.

## 2026-12-13 additions
- Skill journey (work ↔ skill links, per-skill timeline): DONE (code). Not yet seen with real data.
- Talent type dropdown and search filter (0024): DONE. Needs the patch.
- Admin works and opportunities management, 30-day trends, platform settings with DB-enforced feature switches (0025): DONE. Needs the patch.
- Demo mode button (talent and company): DONE.
- Upload quality (P3 colour, q0.95, 4096px ladder, 1280px thumbnails): DONE.
