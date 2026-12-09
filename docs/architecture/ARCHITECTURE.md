# WAHAJ — System Architecture (as implemented, 2026-12-09)

Legend used in every diagram: **solid green = existing (in production since `3deebc4`)**, **blue = new on branch `security/comprehensive-hardening` (not deployed)**, **dashed grey = recommended, NOT implemented**.
Diagrams are Mermaid (editable text; renders on GitHub and in most Markdown tools).

## 1. Assessment of the existing architecture
WAHAJ is a **Backend-as-a-Service three-tier system**. The tiers are logical, not separate servers you operate:

| Tier | Implementation | Responsibility |
|---|---|---|
| 1 Presentation | Static HTML/CSS/vanilla JS in `site/` served by **Cloudflare Workers Static Assets** (`wrangler.jsonc`), PWA (`sw.js`, `manifest.webmanifest`) | UI, navigation, client validation for usability only, safe rendering (`esc()`), ar/en |
| 2 Application / business logic | **Supabase**: Auth (GoTrue), PostgREST API, Realtime, Storage API, **SECURITY DEFINER RPCs + triggers** (business rules), Edge Function `login-username` | Authentication, authorization (RLS + RPC checks), business rules, quotas, validation, audit |
| 3 Data | **Supabase Postgres 16** (RLS on every table, column grants, default privileges closed), private/public Storage buckets | Integrity (constraints, FKs, enums), controlled access, append-only audit |

Key point: the browser holds only the **publishable (anon) key**. It reaches the database *only through Tier 2* (PostgREST/RPC), where every request runs as `anon` or `authenticated` and is filtered by RLS and guard triggers. The service-role key exists only in the Edge Function runtime (Supabase secrets), never in `site/`.

## 2. Logical three-tier architecture
```mermaid
flowchart TB
  classDef exist fill:#E8F5E9,stroke:#2E7D32,color:#111
  classDef new fill:#E3F2FD,stroke:#1565C0,color:#111
  classDef rec fill:#F5F5F5,stroke:#9E9E9E,stroke-dasharray:5 5,color:#555
  U["Users: browser / installed PWA"]:::exist --> TLS["HTTPS / TLS 1.2+ (Cloudflare edge cert, HSTS)"]:::exist
  TLS --> EDGE["Cloudflare edge: DDoS protection on workers.dev"]:::exist
  EDGE -.-> WAF["WAF / rate-limit rules - needs custom domain + plan"]:::rec
  EDGE --> T1
  subgraph T1["Tier 1 - Presentation: Cloudflare Workers Static Assets"]
    UI["index.html, app.html, app.js, landing.js"]:::exist
    SW["Service worker: same-origin shell cache only"]:::exist
    VEN["Vendored supabase-js 2.120.0 + SRI, self-hosted fonts"]:::new
  end
  T1 -->|"HTTPS + anon key + user JWT"| T2
  subgraph T2["Tier 2 - Application: Supabase"]
    AUTH["Auth: email+password, Google OAuth, email confirmation"]:::exist
    API["PostgREST API + Realtime"]:::exist
    RPC["SECURITY DEFINER RPCs + guard triggers: business rules, RBAC, quotas"]:::exist
    Q["Generic quota triggers, can_message fix"]:::new
    EF["Edge Function login-username: throttle + no enumeration"]:::new
    MFA["Admin MFA enforcement"]:::rec
  end
  T2 -->|"RLS-filtered SQL as anon/authenticated"| T3
  subgraph T3["Tier 3 - Data: Supabase Postgres + Storage"]
    DB[("Postgres: RLS on all tables, column grants, closed defaults")]:::exist
    ST[("Storage: works / evidence / company-docs private, avatars public no-list")]:::exist
    LOG[("moderation_log append-only, login_attempts")]:::new
    BK["Point-in-time recovery / tested restore"]:::rec
  end
  EXT1["Cloudflare Turnstile widget"]:::exist -.->|"token, client-side only"| T1
  EXT2["Google Identity OAuth"]:::exist --> AUTH
```

## 3. Security architecture (cross-cutting controls)
```mermaid
flowchart LR
  classDef exist fill:#E8F5E9,stroke:#2E7D32,color:#111
  classDef new fill:#E3F2FD,stroke:#1565C0,color:#111
  classDef rec fill:#F5F5F5,stroke:#9E9E9E,stroke-dasharray:5 5,color:#555
  subgraph P["Presentation"]
    p1["CSP: no inline scripts, connect-src pinned to project"]:::exist
    p2["esc() on all user content, https-only user links"]:::exist
    p3["SRI on all first-party-loaded third-party code"]:::new
    p4["COOP, Permissions-Policy, nosniff, frame-ancestors none"]:::new
  end
  subgraph A["Application"]
    a1["AuthN: Supabase JWT, email confirmation, re-auth for deletion"]:::exist
    a2["AuthZ: RLS + has_admin_permission RBAC, deny by default"]:::exist
    a3["Business rules in triggers: ownership, verified-only publishing, consent"]:::exist
    a4["Quotas: messages, comments, works, reports + 11 more tables"]:::new
    a5["Username-login throttle, uniform responses"]:::new
    a6["Server-side CAPTCHA, admin MFA"]:::rec
  end
  subgraph D["Data"]
    d1["Column-level grants, client cannot set status/role/moderation"]:::exist
    d2["Private buckets + signed URLs, path ownership"]:::exist
    d3["Append-only moderation/audit log"]:::exist
    d4["Extensions moved out of public schema"]:::rec
  end
  P --> A --> D
  OPS["Ops: CI tests, secret scan, i18n check, external-script check"]:::new -.-> P
  OPS -.-> A
  ALERT["Alerting on auth failures / admin actions"]:::rec -.-> A
```

## 4. Data flow and trust boundaries
```mermaid
flowchart LR
  classDef tb fill:#FFF8E1,stroke:#F57F17,color:#111
  subgraph TB1["Trust boundary 1: untrusted client device"]
    B["Browser / PWA: anon key, user JWT in localStorage"]
  end
  subgraph TB2["Trust boundary 2: Cloudflare"]
    S["Static assets + security headers"]
  end
  subgraph TB3["Trust boundary 3: Supabase API gateway"]
    G["Auth / PostgREST / Storage / Realtime / Edge Functions"]
  end
  subgraph TB4["Trust boundary 4: database role switch"]
    R["RLS + guard triggers + SECURITY DEFINER RPCs"]
    DB[("Postgres + Storage objects")]
  end
  subgraph TB5["Trust boundary 5: third parties"]
    GO["Google OAuth"]
    TS["Cloudflare Turnstile"]
  end
  B -->|"1 GET assets over HTTPS"| S
  B -->|"2 sign-in / sign-up"| G
  G -->|"3 redirect OAuth"| GO
  B -->|"4 REST/RPC + JWT"| G --> R --> DB
  B -->|"5 upload image re-encoded in browser"| G
  B -.->|"6 captcha token"| TS
  G -->|"7 signed URLs 1h for private media"| B
```
Every arrow that crosses into TB3/TB4 is re-validated server-side; nothing the client sends (role, owner, status, moderation, verification) is trusted.

## 5. Controls inventory
| Control | Status | Evidence |
|---|---|---|
| HTTPS only, HSTS (1y, includeSubDomains) | EXISTING | `site/_headers`; workers.dev is HTTPS-only at the edge |
| CSP without inline scripts | EXISTING | `_headers`; CI check `No inline scripts` |
| Third-party scripts pinned + SRI | NEW | `site/vendor/supabase-js.*`, `tests/e2e/sri.check.cjs` (incl. tamper test) |
| Third-party CSS/fonts self-hosted | NEW | `site/vendor/fonts`, CSP `font-src 'self'` |
| RLS on every table, no anon writes | EXISTING | DB inventory query (0 tables without RLS, 0 anon write grants) |
| Definer functions pin `search_path` | EXISTING | inventory: 0 without search_path |
| RBAC with least privilege, no self-escalation | EXISTING | `admin_set_role` tests |
| Per-user write quotas | EXTENDED | migration 0021 + tests |
| Username-login throttling / anti-enumeration | NEW (code) | `supabase/functions/login-username` — NOT runtime-tested (no Deno here; function deployment unconfirmed) |
| Audit trail of admin actions | EXISTING | `moderation_log` append-only (tests) |
| Safe, bilingual error handling | IMPROVED | `errMsg()` + e2e test |
| Server-side CAPTCHA | NOT IMPLEMENTED | owner declined enabling Supabase CAPTCHA |
| Admin MFA | NOT IMPLEMENTED | needs Supabase MFA configuration (owner) |
| WAF / custom rate-limit rules | NOT IMPLEMENTED | needs custom domain + Cloudflare plan review |
| Backups / tested restore | NOT VERIFIED | depends on Supabase plan (owner dashboard) |
| Security alerting | NOT IMPLEMENTED | recommendation only |

## 6. HTTPS/TLS verification
| Check | Result | How |
|---|---|---|
| No `http://` resource references | PASS | `grep` over `site/` (only SVG namespace URIs) |
| No third-party `<script src>` in HTML | PASS | CI step + grep |
| HSTS / security headers configured | PASS (config) | `site/_headers` review |
| Live certificate, TLS versions, header delivery on production | BLOCKED | this build environment cannot reach external hosts; verify with the checklist below |

## 7. Deployment and rollback checklist
1. Review and merge the PR from `security/comprehensive-hardening` (owner approval required; `main` auto-deploys).
2. In Supabase SQL Editor run `supabase/patches/2026-12-09-security.sql` (0021, safe to re-run) **before or right after** merging.
3. (Optional) Deploy the Edge Function `login-username` with Verify JWT **off**; it now requires the `login_attempts` table from step 2.
4. Smoke test on production: sign up, sign in (email + username), post a work, like/comment, send a message, report content, open the admin panel.
5. Verify in browser devtools: `vendor/supabase-js.umd.js` loads with no integrity errors; response headers include `Content-Security-Policy`, `Strict-Transport-Security`, `Cross-Origin-Opener-Policy`.
6. **Rollback (frontend):** revert the merge commit on `main` (Cloudflare redeploys the previous build automatically).
7. **Rollback (database):** 0021 is additive. To undo quotas: `drop trigger <table>_quota on public.<table>` for the 11 tables; `can_message` can be restored from migration 0009. `login_attempts` can stay (no client access).
