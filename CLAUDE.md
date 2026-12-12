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
- Visual identity "WAHAJ Bold": navy #001D3E primary (text, buttons, borders), burgundy #6B0F2B secondary, tints #F4E7EC/#FFF1CC, cream #FCF8F5, 2px borders + hard offset shadow (mirrored in RTL). Supersedes the palette section above; blueprint §06 conflict awaiting confirmation.
- Work on `product-completion`; never push/merge `main` (production) or publish to stores without explicit approval in the current request.

## Owner override (2026-12-13): art identity
- The home page's artistic collage style is the project style. Palette from the logo: navy #001D3E, gold #FFBD24, orange flick #E8641B, burgundy #6B0F2B, tints #F4E7EC/#FFF1CC, paper #F6EEE4. Shared rules live in `site/art.css`: pencil titles (`.pc`), the orange title underline, empty-state doodles. Body text stays IBM Plex; decorative effects only on large headings. Keep WCAG AA contrast: do not put #737373 text on paper.
- Laptop (≥1024px) and phone layouts are both first-class; check 320/390/768/1280/1440.
- Talheen (owner-supplied) is the Arabic site font via `site/talheen.css`; Latin, inputs and LTR data stay IBM Plex. Motion: view transitions + scroll reveal, disabled for prefers-reduced-motion.
