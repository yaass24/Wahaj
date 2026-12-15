# CLAUDE.md — WAHAJ | وهج

Read this file, `docs/BUSINESS_RULES.md`, `docs/DESIGN_SYSTEM.md`, `docs/PROJECT_STATUS.md` and `docs/DECISION_LOG.md` before making changes. Never silently change approved decisions; log them in DECISION_LOG.md.

## Product
Bilingual (Arabic/English) talent and skills social + professional network. Flow: Skills → Original Work → Evidence → Recognition → Discovery → Opportunities. Adults 18+, GCC first. Free at launch. Web + iOS + Android share one backend.

## Approved business rules
See `docs/BUSINESS_RULES.md` (BR-01…BR-32). They override any other assumption.

## Official visual identity (2026-12-15) — supersedes all earlier identity notes
Read `docs/BRAND_GUIDELINES.md` and `docs/DESIGN_SYSTEM.md`. Navy logo #0B1F3B with its original gold star · burgundy #6B0F2B (desktop sidebar, accents, active, Spark) · sand #E8DCC6 (secondary surfaces) · off-white #F8F7F4 (page) · white (cards). Fonts: Alexandria 700/800 (headings), Readex Pro 400/500/600 (text), self-hosted. Like = «وهّج / Spark» (four-point spark, burgundy when active). Tokens: `packages/design-tokens` + `site/wahaj.css`; never hardcode colours. **Deprecated:** orange JAMRA direction, 2026-12-13 art identity (pencil titles, orange flick, paper), WAHAJ Bold borders/offset shadows, Talheen and IBM Plex.

## Architecture
pnpm monorepo: `apps/web` (Next.js + TS + Tailwind, Cloudflare Workers via OpenNext), `apps/mobile` (Expo + Expo Router; not a WebView), `packages/*` (tokens, shared rules, types, validation, localization, api-client), `supabase/` (Postgres, Auth, Realtime, RLS), Cloudflare R2 for media (private originals, signed URLs).

## Rules
- Apply `docs/HCI_GUIDELINES.md` (owner's standing HCI/UX framework) to every screen: Nielsen, Shneiderman, Fitts/Hick, WCAG 2.2 AA, 44px targets, labels not placeholders, clear states, no fabricated test results.
- Security gate: every change must keep `scripts/security-check.sh` green and update docs/SECURITY_RELEASE_GATE.md. Never push to `main` without explicit owner approval (main auto-deploys to production). Default DB privileges are closed (0006): every new table/function needs explicit GRANTs + RLS + tests.
- Functional QA: every screen needs an exit path, loading/empty/error states, ar+en, 320–1440px; keep `tests/e2e/qa.crawl.cjs` clean and update docs/qa/ (SCREEN_INVENTORY, DEFECT_LOG, RELEASE_READINESS_REPORT). Report missing approved features as MISSING.
- Store compliance (Google Play/App Store): UGC needs report + block + moderation before launch; account deletion in-app and via web; no fake content or claims.
- Authorization in DB (RLS + security-definer RPCs) and server; never trust client roles. Never ship the service-role key to clients.
- No hardcoded UI strings; ar (RTL) + en (LTR) resources.
- No secrets in git. `.env.example` holds placeholders only.
- Do not claim tests, builds, pushes or deployments that did not succeed.
- Excluded from MVP: payments/WAHAJ Plus, featured/rising talent, minors, live streaming, calls, group chat, message attachments, AI recommendations, auto verification.

## Commands
- `pnpm test` — unit tests (tsx + node:test)
- `node scripts/sync-fonts.mjs` — copy WOFF2 fonts after install
- `pnpm db:test` — apply shim + migrations to local Postgres (run as a Postgres superuser)

## Status
See `docs/product/IMPLEMENTATION_TRACKER.md` (permanent tracker, blueprint 2026-12-09) and `docs/PROJECT_STATUS.md`. Never mark PASS without test evidence.

## Release candidate (2026-12-10)
Final docs in `docs/final/`. Admin permissions require MFA (`aal2`) in the DB (`security_settings.require_admin_mfa`). Website (≥1024px) uses side navigation; phones/PWA use the bottom tab bar.

## Owner overrides (2026-12-09)
- Work on a feature branch; never push/merge `main` (production) or publish to stores without explicit approval in the current request.
- Laptop (≥1024px) and phone layouts are both first-class; check 320/390/768/1280/1440.
