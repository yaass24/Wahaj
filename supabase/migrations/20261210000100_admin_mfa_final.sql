-- WAHAJ — 0022: admin MFA enforcement (aal2), reposts, rich media works, admin categories/stats/security.
-- ===== Admin MFA: administrative permissions require an MFA-verified session (JWT aal = 'aal2') =====
create table if not exists public.security_settings (
  id boolean primary key default true check (id),
  require_admin_mfa boolean not null default true,
  updated_at timestamptz not null default now()
);
insert into public.security_settings (id) values (true) on conflict do nothing;
alter table public.security_settings enable row level security;
revoke all on public.security_settings from public, anon, authenticated;

create or replace function public.session_is_mfa()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce(auth.jwt() ->> 'aal', 'aal1') = 'aal2' or not coalesce((select require_admin_mfa from security_settings where id), true);
$$;
grant execute on function public.session_is_mfa() to authenticated;

create or replace function public.has_admin_permission(perm text)
returns boolean language sql stable security definer set search_path = public as $$
  select public.session_is_mfa() and exists (
    select 1 from admin_members m
    join admin_role_permissions rp on rp.role_id = m.role_id
    join profiles p on p.id = m.user_id and p.status = 'active'
    where m.user_id = auth.uid() and rp.permission_code = perm);
$$;
create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select public.session_is_mfa() and exists (select 1 from admin_members m join profiles p on p.id = m.user_id and p.status = 'active' where m.user_id = auth.uid());
$$;
-- lets the UI tell an admin "enable two-step verification" without granting anything
create or replace function public.admin_membership_pending_mfa()
returns boolean language sql stable security definer set search_path = public as $$
  select not public.session_is_mfa() and exists (select 1 from admin_members m join profiles p on p.id = m.user_id and p.status = 'active' where m.user_id = auth.uid());
$$;
revoke execute on function public.admin_membership_pending_mfa() from public, anon;
grant execute on function public.admin_membership_pending_mfa() to authenticated;
