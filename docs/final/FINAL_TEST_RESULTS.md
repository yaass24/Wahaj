# Final test results — branch `release/final` (2026-12-10)
All runs are local. "Mocked" = real browser + real app code, Supabase client replaced by a mock; it proves UI wiring, **not** live backend behaviour.

| Suite | Command | Result |
|---|---|---|
| DB authorization / business rules (Postgres 16 + Supabase shim, synthetic users of every role) | `bash tests/db/run.sh` (as postgres) | **223 PASS** |
| End-to-end, mocked backend (individual, company, admin, MFA, guest) | `node tests/e2e/app.mock.cjs` | **77 PASS**, 0 FAIL |
| Same with CAPTCHA enabled | `CAPTCHA=1 node tests/e2e/app.mock.cjs` | 0 FAIL |
| Public crawl (7 pages × 8 widths × ar/en: overflow, names, 44px, dir, JS errors) | `node tests/e2e/qa.crawl.cjs` | **PASS** |
| Signed-in crawl (33 routes × roles × 4 widths × ar/en = 264 views) | `node tests/e2e/qa.app.crawl.cjs` | **PASS** |
| Vendored script integrity (load + tamper) | `node tests/e2e/sri.check.cjs` | **3 PASS** |
| i18n completeness | `node scripts/check-i18n.mjs` | **PASS** (568 keys, ar/en paired) |
| Unit tests (shared rules) | `npx tsx --test tests/*.test.ts` | **12/12 PASS** |
| Secret scan | `bash scripts/check-secrets.sh` | **PASS** |
| DB patch idempotency (run twice on a DB at the previous version) | see FINAL_RELEASE_CHECKLIST | **PASS** |

## Not executed (honest status)
| Area | Status | Reason |
|---|---|---|
| Live integration against production Supabase (two real accounts messaging, uploads) | NOT TESTED | build environment has no outbound network; needs owner smoke test (checklist) |
| Edge Function `login-username` runtime | NOT TESTED | no Deno runtime; deployment unconfirmed |
| Native iOS / Android | BLOCKED | apps not built (see KNOWN_LIMITATIONS) |
| Cross-browser (Firefox, Safari) | NOT TESTED | only Chromium available here |
| Screen readers (VoiceOver/TalkBack/NVDA) | NOT TESTED | automated name/role checks only |
| Lighthouse / real-device performance | NOT TESTED | no Lighthouse in environment; sizes measured instead |
