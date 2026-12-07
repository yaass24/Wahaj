# CLAUDE.md — WAHAJ | وهج

Read this file, `docs/BUSINESS_RULES.md`, `docs/DESIGN_SYSTEM.md`, `docs/PROJECT_STATUS.md` and `docs/DECISION_LOG.md` before making changes. Never silently change approved decisions; log them in DECISION_LOG.md.

## Product
Bilingual (Arabic/English) talent and skills social + professional network. Flow: Skills → Original Work → Evidence → Recognition → Discovery → Opportunities. Adults 18+, GCC first. Free at launch. Web + iOS + Android share one backend.

## Approved business rules
See `docs/BUSINESS_RULES.md` (BR-01…BR-32). They override any other assumption.

## Approved visual identity (2026-12-08)
Clean, minimal, content-first. Palette: burgundy #6B0F2B (sidebar, primary, active), white #FFFFFF (~70%), #F7F7F7 secondary, #E5E5E5 borders, #171717 text, #737373 muted, gold #FFBD24 (~1%, sparkle/verification only). **No** cobalt, orange, sage, sand or navy; no gradients, glass, textures, heavy shadows or coloured category cards. Fonts: IBM Plex Sans Arabic / IBM Plex Sans only, self-hosted WOFF2 via the `Wahaj Sans` unicode-range family; weights 400 text, 500 nav/buttons, 600 section headings, 700 main headings (see typography.ts). Lucide outline icons. Do not redesign the logo. Tokens live in `packages/design-tokens` — never hardcode colours in components.

## Architecture
pnpm monorepo: `apps/web` (Next.js + TS + Tailwind, Cloudflare Workers via OpenNext), `apps/mobile` (Expo + Expo Router; not a WebView), `packages/*` (tokens, shared rules, types, validation, localization, api-client), `supabase/` (Postgres, Auth, Realtime, RLS), Cloudflare R2 for media (private originals, signed URLs).

## Rules
- Apply `docs/HCI_GUIDELINES.md` (owner's standing HCI/UX framework) to every screen: Nielsen, Shneiderman, Fitts/Hick, WCAG 2.2 AA, 44px targets, labels not placeholders, clear states, no fabricated test results.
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
See `docs/PROJECT_STATUS.md`.
