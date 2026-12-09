# WAHAJ | وهج

Talent and skills social and professional network. Arabic and English, web, iOS and Android.

Live: https://wahaj.platformy.workers.dev · Status: web platform complete (release candidate on `release/final`); native apps blocked — see [docs/final/FINAL_PROJECT_REPORT.md](docs/final/FINAL_PROJECT_REPORT.md) and [KNOWN_LIMITATIONS](docs/final/KNOWN_LIMITATIONS.md).

## Developer setup
- Web: static files in `site/` (no build). Serve locally with any static server; set `site/config.js` (publishable key only).
- Database: `supabase/migrations/*` (versioned). Local tests: Postgres 16, then `DB=wahaj_rls bash tests/db/run.sh` as the postgres user.
- Tests: `node tests/e2e/app.mock.cjs`, `node tests/e2e/qa.crawl.cjs`, `node tests/e2e/qa.app.crawl.cjs`, `node tests/e2e/sri.check.cjs`, `node scripts/check-i18n.mjs`, `bash scripts/security-check.sh`.
- Deploy: `main` auto-deploys to Cloudflare Workers (owner approval required). DB changes: run the matching file in `supabase/patches/`.
- Rules: [CLAUDE.md](CLAUDE.md) · Architecture: [docs/architecture/ARCHITECTURE.md](docs/architecture/ARCHITECTURE.md) · Security: [SECURITY_AUDIT_REPORT.md](SECURITY_AUDIT_REPORT.md)
