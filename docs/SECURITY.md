# Security

## Implemented and tested (`tests/db/rls_test.sql`, 23 checks, run in CI)
- RLS enabled on every table created so far. The baseline revokes all client grants, then grants the minimum back.
- Column-level grants mean clients can't change `account_type`, `status`, `age_confirmed_at` or skill verification fields.
- Admin rights come only from `admin_members` and are checked server-side by `has_admin_permission()`. Suspended admins lose them. Self-granting is blocked.
- Signup requires 18+ confirmation. Only `individual` or `company` account types are accepted, never admin.
- Blocking hides profiles both ways, removes follows and prevents re-following. Block lists are private.
- Hidden optional details (location, links, achievements) are visible only to the owner.
- Taxonomy writes are limited to `taxonomy.manage`. Duplicate skill names are rejected.
- CI includes a secret scan (`scripts/check-secrets.sh`). `.env` files are gitignored.

## Not yet implemented (tracked in PROJECT_STATUS.md)
Content, verification evidence, company, messaging and moderation tables, with their RLS; audit log immutability; rate limiting and Turnstile; CSP and secure headers at the Cloudflare edge; R2 signed URLs; upload validation.

## Rules
Never ship the Supabase service-role key to web or mobile. Never trust client-supplied roles. Report vulnerabilities privately to the owner.
