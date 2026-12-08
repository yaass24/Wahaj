# Security Release Gate — branch `security-hardening` (2026-12-08)

Evidence: `tests/db/rls_test.sql` (75 checks, PASS on Postgres 16 + auth/storage shim), `tests/e2e/app.mock.cjs` (19 checks; 24 with `CAPTCHA=1`, mocked Supabase), `scripts/security-check.sh`.
Shim ≠ real Supabase: auth.uid() simulated, Storage reduced to its RLS table. Real PostgREST/Auth/Storage tests: **BLOCKED** (no network/Docker in build environment).

| ID | Control | Status | Evidence / note |
|---|---|---|---|
| SEC-01 | Anonymous cannot read private account data | PASS | RLS tests (status, age, locale, settings) |
| SEC-02 | Users cannot read others' restricted fields | PASS | hidden location/links, get_my_account own-row |
| SEC-03 | Users cannot modify others' records | PASS | bulk update/delete, works, storage objects |
| SEC-04 | Column privileges protect fields | PASS | account_type/status/verification/moderation |
| SEC-05 | Embedded relationships do not bypass privacy | PASS (SQL join) / NOT TESTED (PostgREST embed) | |
| SEC-06 | Direct API cannot bypass RLS | PASS (SQL roles) / BLOCKED (HTTP) | |
| SEC-07 | Metadata cannot create admins | PASS | signup + post-signup metadata tests |
| SEC-08 | Unauthorized role grants blocked | PASS | user + moderator escalation tests |
| SEC-09 | Suspended admins lose rights | PASS | |
| SEC-10 | Internal RPCs not client-callable | PASS | is_blocked_between, trigger fns, quota fns |
| SEC-11 | SECURITY DEFINER safe search_path | PASS | automated check over all functions |
| SEC-12 | Skill verification not user-modifiable | PASS | |
| SEC-13 | Age gate cannot be bypassed | PASS | unconfirmed OAuth user cannot act/publish |
| SEC-14 | Invalid account types rejected | PASS | |
| SEC-15 | Blocking enforced via API | PASS | profiles, follows, works |
| SEC-16 | Ownership cannot be reassigned | PASS | skills, links, works, image paths |
| SEC-17 | No SQL injection / unsafe dynamic SQL | PASS | no dynamic SQL in migrations; SDK eq() only |
| SEC-18 | No unsafe PostgREST filter construction | PASS | no .or()/raw filters; username validated |
| SEC-19 | XSS tests | PASS (mocked UI) | stored XSS renders as text; strict CSP blocks injected handlers |
| SEC-20 | Unsafe URL schemes rejected | PASS | DB check: https only |
| SEC-21 | OAuth redirects restricted | FAIL (config) | Supabase allowlist has `/**` wildcard → owner to replace with exact URLs |
| SEC-22 | Recovery redirects restricted | FAIL (config) | same as SEC-21 |
| SEC-23 | Minimal account enumeration | PARTIAL | generic UI messages; provider endpoints not testable here |
| SEC-24 | CAPTCHA enforced at auth endpoint | BLOCKED | code ready; needs Turnstile site key + Supabase CAPTCHA enabled |
| SEC-25 | Auth abuse controls verified | NOT TESTED | Supabase default rate limits; DB quotas on works/reports PASS |
| SEC-26 | supabase-js pinned + SRI | BLOCKED | manual workflow `Vendor supabase-js` ready; owner must run it |
| SEC-27 | No inline scripts | PASS | CI check + grep |
| SEC-28 | Effective CSP verified | PASS (local server) / NOT TESTED (live) | |
| SEC-29 | Effective headers verified | NOT TESTED (live) | |
| SEC-30 | No privileged creds in frontend | PASS | only publishable key |
| SEC-31 | No privileged creds in git history | PASS | history scan |
| SEC-32 | CI least privilege | PARTIAL | `contents: read`; actions pinned by tag, not SHA |
| SEC-33 | Security checks before prod deploy | PARTIAL | CI runs on PR; Cloudflare deploys main independently → owner approval process |
| SEC-34 | DB regression tests pass | PASS | 75/75 |
| SEC-35 | Real PostgREST integration tests | BLOCKED | |
| SEC-36 | Existing browser tests pass | PASS | |
| SEC-37 | New browser security tests pass | PASS | |
| SEC-38 | Backup/restore verified | NOT TESTED | free tier: no PITR; manual `pg_dump` procedure needed |
| SEC-39 | Privacy/terms reviewed for launch | FAIL | drafts; operator identity pending |
| SEC-40 | International transfer risk reviewed | NOT TESTED | data in ap-south-1 (Mumbai); needs PDPL legal review |
| SEC-41 | Incident response documented | NOT TESTED | |
| SEC-42 | Free-tier limits documented | PARTIAL | Cloudflare does not protect direct Supabase API traffic |
| SEC-43 | No open critical/high vulns | PASS (known) | none confirmed |
| SEC-44 | No mandatory control untested | FAIL | see BLOCKED / NOT TESTED rows |
| SEC-45 | Prod deploy needs owner approval | PASS | work kept on branch |

**Release decision: NOT READY for public launch.** Safe to merge for continued private testing once the owner approves and runs `supabase/patches/2026-12-08-ALL-PENDING.sql`.
Not done in this pass: OWASP ASVS traceability matrix (official data download blocked here), store-compliance pack (account deletion, terms acceptance, child-safety page) — next phase.

## 2026-12-08 — Moderation panel (0011)
- `admin_moderate` SECURITY DEFINER, pinned search_path; checks `has_admin_permission` per action in the DB (suspend/restore need `accounts.manage`, works/reports need `moderation.manage`); moderators cannot act on themselves.
- `moderation_log` append-only (trigger blocks UPDATE/DELETE, even for owner); readable only with `audit.read` / `moderation.manage`.
- Client `?admin=1` view is UI only; all enforcement in DB. RLS tests: 125 PASS.

## 2026-12-09 — Notifications (0012)
- `notifications` written only by SECURITY DEFINER trigger on `user_follows` (insert → notify, delete → remove; skipped when blocked). Clients: SELECT own rows, UPDATE `read_at` only. Forged inserts and reassignment rejected (tests).
- `my_notifications` / `unread_notification_count` SECURITY DEFINER filtered by `auth.uid()` and block state. Realtime filtered by `user_id`. RLS tests: 132 PASS.
