-- WAHAJ patch: secure default privileges (run once on the existing project, after 2026-12-08-security-hardening.sql).

-- WAHAJ — 0006: secure-by-default privileges for FUTURE objects (audit 2026-12-08)
-- New tables/sequences/functions created by the migration role get NO client access until a
-- migration grants it explicitly. Existing objects keep the grants set in 0003/0005.
alter default privileges in schema public revoke all on tables from anon, authenticated;
alter default privileges in schema public revoke all on sequences from anon, authenticated;
alter default privileges in schema public revoke execute on functions from public, anon, authenticated;
-- PostgreSQL grants EXECUTE on new functions to PUBLIC globally; the per-schema form above cannot
-- remove a global default, so revoke it globally for objects created by the migration role.
alter default privileges revoke execute on functions from public;
