-- WAHAJ patch: admin portal (users, roles, audit) (0016). SAFE TO RE-RUN. Run AFTER 2026-12-09-companies.sql.

-- WAHAJ — 0016: admin users search, role management (no self-escalation), audit of role changes.
alter table public.moderation_log drop constraint if exists moderation_log_action_check;
alter table public.moderation_log add constraint moderation_log_action_check check (action in ('suspend', 'restore', 'remove_work', 'restore_work', 'dismiss_report', 'action_report', 'remove_comment', 'restore_comment', 'verify_skill', 'verify_company', 'remove_opportunity', 'grant_role', 'revoke_role'));

create or replace function public.admin_search_users(q text default '', max_rows int default 50)
returns table (id uuid, username text, display_name text, account_type text, status text, created_at timestamptz, open_reports int, roles text)
language sql stable security definer set search_path = public as $$
  select p.id, p.username::text, p.display_name, p.account_type::text, p.status::text, p.created_at,
         (select count(*)::int from reports r where r.profile_id = p.id and r.status in ('open', 'in_review')),
         (select string_agg(ar.name, ', ') from admin_members m join admin_roles ar on ar.id = m.role_id where m.user_id = p.id)
  from profiles p
  where public.has_admin_permission('accounts.manage')
    and (coalesce(btrim(q), '') = '' or p.username ilike '%' || ltrim(btrim(q), '@') || '%' or p.display_name ilike '%' || btrim(q) || '%')
  order by p.created_at desc limit least(greatest(max_rows, 1), 100);
$$;

create or replace function public.admin_set_role(target uuid, role_name text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.has_admin_permission('admins.manage') then raise exception 'forbidden' using errcode = '42501'; end if;
  if target = auth.uid() then raise exception 'you cannot change your own roles' using errcode = '42501'; end if;
  if not exists (select 1 from profiles where id = target and status = 'active') then raise exception 'user not active' using errcode = '22023'; end if;
  delete from admin_members where user_id = target;
  if role_name is not null and role_name <> '' then
    if not exists (select 1 from admin_roles where name = role_name) then raise exception 'unknown role' using errcode = '22023'; end if;
    insert into admin_members (user_id, role_id, granted_by) select target, r.id, auth.uid() from admin_roles r where r.name = role_name;
    insert into moderation_log (actor_id, action, target_profile, reason) values (auth.uid(), 'grant_role', target, role_name);
  else
    insert into moderation_log (actor_id, action, target_profile, reason) values (auth.uid(), 'revoke_role', target, 'all roles');
  end if;
end $$;

create or replace function public.admin_audit_log(max_rows int default 100)
returns table (id uuid, action text, created_at timestamptz, reason text, actor_username text, target_username text, target_work uuid)
language sql stable security definer set search_path = public as $$
  select l.id, l.action, l.created_at, l.reason, a.username::text, t.username::text, l.target_work
  from moderation_log l left join profiles a on a.id = l.actor_id left join profiles t on t.id = l.target_profile
  where public.has_admin_permission('audit.read')
  order by l.created_at desc limit least(greatest(max_rows, 1), 200);
$$;

revoke execute on function public.admin_search_users(text, int), public.admin_set_role(uuid, text), public.admin_audit_log(int) from public, anon;
grant execute on function public.admin_search_users(text, int), public.admin_set_role(uuid, text), public.admin_audit_log(int) to authenticated;
revoke execute on function public.admin_grant_role(uuid, text) from authenticated; -- superseded by admin_set_role (audited, no self-escalation)
