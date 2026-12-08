# Project Status

Updated 2026-12-08. Status labels: Implemented · Tested · Deployed · Awaiting credentials · Awaiting approval · Not implemented.

**Environment limit this session:** npm registry access was blocked, so no framework packages (Next.js, Expo, Supabase client) could be installed, and no web or mobile build has been run.

| Area | Status |
|---|---|
| Monorepo root, workspace config | Implemented |
| Design tokens (new palette), CSS vars, Tailwind preset | Implemented · Tested (palette + WCAG contrast) |
| DB migration 0001: enums, business-day function | Implemented · Tested (applies on PG16) |
| DB migration 0002: profiles, settings, admin RBAC, taxonomy, skills, follows, blocks | Implemented · Tested (applies) — RLS **not yet written** |
| DB: content, trust, companies, messaging, notifications, moderation, audit | Not implemented |
| RLS for accounts/taxonomy/follows/blocks (migration 0003) | Implemented · Tested (23 checks) |
| RLS for content, trust, companies, messaging | Not implemented |
| CI (unit, migrations+RLS, secret scan) | Implemented · not yet run on GitHub |
| Working web client `site/app.html` (auth email+Google, reset, 18+ onboarding, profile edit, skills, public profile) | Implemented · Tested with mocked Supabase (11 checks) · awaiting Supabase project |
| Full web app (Next.js) | Not implemented |
| Mobile app (Expo) | Not implemented |
| Admin portal | Not implemented |
| Cloudflare Workers + GitHub auto-deploy → https://wahaj.platformy.workers.dev | Deployed (owner-confirmed build success) |
| Supabase project `ibhlhuvlcepxrhoykzzg` (Mumbai, free) | Created by owner · setup.sql run by owner |
| Google sign-in | Enabled in Supabase · Google OAuth app published (In production, unverified) |
| Privacy / Terms pages | Draft (ar/en) · need legal review |
| Editorial redesign (reference: portfolio site) | Design preview awaiting owner approval |

| Logo: dark PNG supplied; white variant derived | Awaiting owner confirmation of white variant |
| Typography tokens, self-hosted font setup, script detection | Implemented · Tested (unit). WOFF2 files not yet copied (needs `pnpm install` + sync script) |
| Profile builder (Notion-style blocks) | Requested 2026-12-08 · Not implemented |

## Next steps (in order)
1. Migrations 0003–0007 (works/boards/social, verification/reviews, companies/opportunities, messaging/notifications/reports/audit, functions) and 0008 RLS, plus SQL RLS tests in `tests/db/`.
2. Shared packages: `shared` (business rules, status transitions), `localization` (ar/en), `validation`.
3. `apps/web` Next.js + Tailwind using the token preset; OpenNext + Wrangler config.
4. `apps/mobile` Expo Router app using the same tokens; FLAG_SECURE / iOS capture detection.
5. GitHub Actions: tests, migration check, builds.

## Security audit 2026-12-08
See docs/SECURITY.md. Migration 0005 must be applied to the live project via supabase/patches/2026-12-08-security-hardening.sql.

## Branch security-hardening (2026-12-08)
Works (image + text, public/private), home feed, work page, delete, reporting (works/profiles), blocking UI, live landing showcase, migrations 0006–0007, private Supabase Storage bucket with signed URLs. Gate: docs/SECURITY_RELEASE_GATE.md. Live DB update: supabase/patches/2026-12-08-ALL-PENDING.sql (run after merge approval).
