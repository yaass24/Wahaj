# WAHAJ — Security Audit Report (2026-12-09)

Scope: repository `yaass24/Wahaj` at `main@3deebc4` + branch `security/comprehensive-hardening`. Method: source review, database privilege inventory on a local Postgres 16 with a Supabase shim, automated tests (local only). **No active testing against production.** Standards: OWASP Top 10:2025, ASVS 4/5 (selected L1/L2 controls), API Security Top 10 (2023), CWE. This report makes no claim of complete security or OWASP certification.

## 1. Executive summary
The application already enforced authorization in the database (RLS on all tables, column grants, guard triggers, closed default privileges). The audit found **1 High, 3 Medium and 3 Low** issues; all are fixed on the branch except where noted, with regression tests. Main residual risks are configuration items that need the owner: server-side CAPTCHA, admin MFA, backups/restore verification and alerting.

## 2. Architecture inventory
See `docs/architecture/ARCHITECTURE.md` (three-tier, security and data-flow diagrams with trust boundaries). Entry points: static pages (`/`, `/app.html`, legal pages), Supabase Auth, PostgREST tables/RPCs, Realtime (`messages`, `notifications`), Storage buckets (`works`, `evidence`, `company-docs` private; `avatars` public, no listing), Edge Function `login-username` (deployment unconfirmed). No webhooks, background jobs, payments or AI features exist.

## 3. Threat model (abbreviated)
Assets: accounts, private messages, verification evidence, company documents, applications, admin powers. Actors: anonymous visitors, bots, ordinary users, companies, moderators, compromised third-party CDN. Key abuse cases reviewed: privilege escalation to admin, cross-user reads (messages, applications, evidence), self-verification, publishing by unverified companies, review/recommendation fraud, spam/flooding, account enumeration, supply-chain script injection, block-relationship disclosure.

## 4. OWASP Top 10:2025 coverage
| Category | Result | Notes |
|---|---|---|
| A01 Broken Access Control | 1 finding fixed (F-02) | 208 DB authorization tests incl. IDOR/BOLA, role escalation, cross-tenant |
| A02 Security Misconfiguration | 2 Low fixed (F-07), 1 residual (F-08) | headers, extensions schema |
| A03 Software Supply Chain | 1 High + 1 Low fixed (F-01, F-05) | vendored + SRI; Actions pinned by tag (residual) |
| A04 Cryptographic Failures | No finding | Supabase Auth (bcrypt), TLS, CSPRNG `crypto.randomUUID`; tokens in localStorage (residual) |
| A05 Injection | No finding | PostgREST parameterization; dynamic SQL only via `format(%I)` with trigger-defined identifiers; all user text escaped (`esc`), user links https-only in DB |
| A06 Insecure Design | 1 Medium fixed (F-03) | quotas; consent & prior-dealings rules for reviews |
| A07 Authentication Failures | 1 Medium fixed in code (F-04) | runtime-untested (see 14) |
| A08 Integrity Failures | covered by F-01 | SRI + tamper test |
| A09 Logging & Alerting | Partial | append-only `moderation_log`; structured, PII-free logs in Edge Function; no alerting (residual) |
| A10 Exceptional Conditions | 1 Low fixed (F-06) | generic + bilingual errors, no SQL details |

## 5. Confirmed vulnerabilities and fixes
| ID | Sev | CWE | Component / evidence | Fix | Test |
|---|---|---|---|---|---|
| F-01 | High | CWE-829, CWE-494 | `site/app.html:13`, `site/index.html:218` loaded `@supabase/supabase-js@2` (floating major, no SRI) from jsDelivr into a page holding user sessions | Vendored exact 2.120.0 from the npm registry via GitHub Actions (npm sha512 verified), `integrity=sha384-…`, removed jsDelivr from `script-src` | `tests/e2e/sri.check.cjs`: loads on both pages; tampered file blocked |
| F-02 | Medium | CWE-639 | `can_message(sender, recipient)` SECURITY DEFINER, executable by `anon` for arbitrary IDs → reveals block relationships/settings between third parties | Answers only for `sender = auth.uid()`; revoked from anon; honours `verified_companies` | DB tests (anon denied; other sender → false) |
| F-03 | Medium | CWE-770 (API4) | No per-user insert limits on follows, likes, bookmarks, boards, suggestions, applications, saved candidates, links, achievements, blocks, company requests | Generic `quota_guard` trigger (hour/day/total) on 11 tables | DB tests (links cap, suggestions/day) |
| F-04 | Medium | CWE-307, CWE-204 | `login-username` Edge Function: all logins come from the function's IP (per-IP Auth limits ineffective per account); different responses for unknown vs known usernames when CAPTCHA/unconfirmed | Hashed per-username + per-IP throttle (`login_attempts`, service-role only), unknown usernames take the same Auth path, PII-free logs | Code review only — **NOT TESTED** at runtime |
| F-05 | Low | CWE-829 | Font CSS from jsDelivr (`@5` floating) — third-party CSS can exfiltrate via selectors | Self-hosted fonts (`site/vendor/fonts`), CSP `font-src 'self'`, jsDelivr removed from `style-src` | e2e + crawlers pass with local fonts |
| F-06 | Low | CWE-209/CWE-755 | Server business-rule errors fell back to a generic message (unhelpful) | Mapped to specific bilingual messages; unknown errors stay generic | e2e: no SQL/table names leak |
| F-07 | Low | CWE-693 | Missing `Cross-Origin-Opener-Policy`, narrow `Permissions-Policy` | Added COOP `same-origin-allow-popups`, extended Permissions-Policy, `X-Permitted-Cross-Domain-Policies` | config review |

## 6–12. Area findings
- **AuthN/AuthZ:** Supabase JWT; email confirmation; re-authentication for account deletion; requested username applied only after confirmation; RBAC via `admin_members`/`has_admin_permission`; suspended admins lose all permissions; no self-role changes (all tested).
- **API:** every table behind RLS; writes restricted by column grants (client cannot set owner/status/moderation/verification); business transitions enforced by triggers; list RPCs bounded (`least(max_rows, 100/200)`).
- **Database & storage:** 0 tables without RLS, 0 anon write grants, 0 definer functions without `search_path` (inventory query in this audit). Buckets restrict MIME (`image/jpeg|webp`) and size; uploads re-encoded client-side; private media via 1-hour signed URLs; folder = owner id enforced.
- **Dependencies:** only runtime dependency is supabase-js (now pinned + SRI); Turnstile and Google Identity scripts are loaded dynamically from their vendors (cannot be pinned; CSP-restricted origins).
- **Infrastructure:** Cloudflare Workers Static Assets; HTTPS-only; HSTS; CI has `contents: read`; vendoring workflow pushes only to review branches.

## 13. AI security
Not applicable — the application contains no AI/LLM features.

## 14. Security test results
| Suite | Result |
|---|---|
| DB authorization (`tests/db/rls_test.sql`) | **208 PASS** |
| Browser, mocked backend (`tests/e2e/app.mock.cjs`) | **65 PASS** (+ CAPTCHA run 0 FAIL) |
| SRI load + tamper (`tests/e2e/sri.check.cjs`) | **3 PASS** |
| Public crawl (7 pages × 8 widths × ar/en) | **PASS** (no issues) |
| Signed-in crawl (248 views) | **PASS** (no issues) |
| i18n completeness | **PASS** (499 keys) |
| Secret scan | **PASS** |
| Edge Function runtime | **NOT TESTED** (no Deno runtime; deployment unconfirmed) |
| Live TLS/headers on production | **BLOCKED** (no outbound access from build environment) |

## 15. Functional regression
All flows covered by the e2e suite PASS on the branch: sign up/in (email, username, Google button), onboarding, profile edit/avatar/cover, works (image/text/link, drafts), likes/comments/saves/boards, messaging, notifications, follows, search, verification, opportunities (company + individual), recommendations, admin portal, settings, account deletion. Mocked backend: proves UI wiring, not live Supabase behaviour.

## 16. Remaining risks
| Risk | Level | Owner action |
|---|---|---|
| No server-side CAPTCHA on sign-up/login | Medium | Enable Supabase Auth CAPTCHA with the Turnstile secret (Dashboard → Auth → Bot protection) |
| Admin accounts without MFA | Medium | Enable Supabase MFA; require it for admin members |
| Session tokens in localStorage (supabase-js default) | Low–Medium | Mitigated by strict CSP; keep CSP strict |
| `pg_trgm`, `citext` extensions in `public` | Low | Move to `extensions` schema in a maintenance window |
| GitHub Actions pinned by tag, not SHA | Low | Pin to commit SHAs |
| Backups / restore untested; no alerting | Medium | Check Supabase plan backups; set log-based alerts |
| Storage trusts declared image MIME | Low | Served as images with nosniff; consider server-side re-encoding |

## 17. Manual configuration
1. Run `supabase/patches/2026-12-09-security.sql`. 2. Deploy `login-username` (Verify JWT off) if username login is wanted. 3. Items in section 16.

## 18. Production readiness
**Ready to merge after review**, conditional on running the 0021 patch and a production smoke test (checklist in ARCHITECTURE.md §7).

## 19. Future improvements
Server-side image re-encoding, SHA-pinned Actions, alerting, periodic dependency re-vendoring, CSP `style-src` without `'unsafe-inline'` (requires refactoring inline style attributes).
