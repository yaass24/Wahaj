-- WAHAJ patch: admin completion (0025). SAFE TO RE-RUN. Run after 2026-12-13-talent-type.sql.

-- 0025 Admin completion (owner 2026-12-13): content and opportunity management lists, 30-day time series, platform settings.
-- Every function is SECURITY DEFINER with a pinned search_path, checks a server-side admin permission (MFA enforced by
-- has_admin_permission), is revoked from public/anon, and writes to moderation_log where it changes something.

-- audit log accepts the new actions
alter table public.moderation_log drop constraint if exists moderation_log_action_check;
alter table public.moderation_log add constraint moderation_log_action_check check (action in ('suspend', 'restore', 'remove_work', 'restore_work', 'dismiss_report', 'action_report', 'remove_comment', 'restore_comment', 'verify_skill', 'verify_company', 'remove_opportunity', 'grant_role', 'revoke_role', 'restore_opportunity', 'set_setting'));

-- ---------- permission for platform settings (super_admin gets it like every other permission) ----------
insert into public.admin_permissions (code, description) values ('settings.manage', 'Change platform settings: maintenance, announcement, feature switches')
on conflict (code) do nothing;
insert into public.admin_role_permissions (role_id, permission_code)
select r.id, 'settings.manage' from public.admin_roles r where r.name = 'super_admin'
on conflict do nothing;

-- ---------- content: list every work (including removed, private, drafts) for moderators ----------
create or replace function public.admin_list_works(q text default '', state text default 'all', max_rows int default 50)
returns table (id uuid, title text, kind text, status text, visibility text, moderation text, created_at timestamptz,
               owner_id uuid, owner_username text, owner_name text, open_reports bigint, thumb_path text, image_path text)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.has_admin_permission('moderation.manage') then raise exception 'forbidden' using errcode = '42501'; end if;
  if state not in ('all', 'active', 'removed', 'reported') then raise exception 'bad state' using errcode = '22023'; end if;
  return query
  select w.id, w.title, w.kind::text, w.status::text, w.visibility::text, w.moderation::text, w.created_at,
         p.id, p.username::text, p.display_name,
         (select count(*) from reports r where r.work_id = w.id and r.status = 'open'),
         w.thumb_path, w.image_path
  from works w join profiles p on p.id = w.owner_id
  where (state = 'all' or (state = 'active' and w.moderation = 'active') or (state = 'removed' and w.moderation = 'removed')
         or (state = 'reported' and exists (select 1 from reports r where r.work_id = w.id and r.status = 'open')))
    and (coalesce(btrim(q), '') = '' or public.normalize_search(w.title) like '%' || public.normalize_search(btrim(q)) || '%'
         or p.username::text like '%' || lower(ltrim(btrim(q), '@')) || '%')
  order by w.created_at desc
  limit least(greatest(max_rows, 1), 200);
end $$;
revoke all on function public.admin_list_works(text, text, int) from public, anon;
grant execute on function public.admin_list_works(text, text, int) to authenticated;

-- ---------- opportunities: list with application counts; restore after removal ----------
create or replace function public.admin_list_opportunities(q text default '', state text default 'all', max_rows int default 50)
returns table (id uuid, title text, type text, status text, moderation text, deadline date, created_at timestamptz,
               company_id uuid, company_username text, company_name text, applications bigint, pending bigint)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.has_admin_permission('moderation.manage') then raise exception 'forbidden' using errcode = '42501'; end if;
  if state not in ('all', 'published', 'draft', 'closed', 'removed') then raise exception 'bad state' using errcode = '22023'; end if;
  return query
  select o.id, o.title, o.type::text, o.status::text, o.moderation::text, o.deadline, o.created_at,
         p.id, p.username::text, p.display_name,
         (select count(*) from applications a where a.opportunity_id = o.id),
         (select count(*) from applications a where a.opportunity_id = o.id and a.status in ('submitted', 'under_review'))
  from opportunities o join profiles p on p.id = o.company_id
  where (state = 'all' or (state = 'removed' and o.moderation = 'removed') or (state <> 'removed' and o.moderation = 'active' and o.status::text = state))
    and (coalesce(btrim(q), '') = '' or public.normalize_search(o.title) like '%' || public.normalize_search(btrim(q)) || '%'
         or p.username::text like '%' || lower(ltrim(btrim(q), '@')) || '%')
  order by o.created_at desc
  limit least(greatest(max_rows, 1), 200);
end $$;
revoke all on function public.admin_list_opportunities(text, text, int) from public, anon;
grant execute on function public.admin_list_opportunities(text, text, int) to authenticated;

create or replace function public.admin_restore_opportunity(opp uuid, reason text default null)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.has_admin_permission('moderation.manage') then raise exception 'forbidden' using errcode = '42501'; end if;
  update opportunities set moderation = 'active' where id = opp;
  insert into moderation_log (actor_id, action, reason) values (auth.uid(), 'restore_opportunity', left(opp::text || ': ' || coalesce(reason, ''), 1000));
end $$;
revoke all on function public.admin_restore_opportunity(uuid, text) from public, anon;
grant execute on function public.admin_restore_opportunity(uuid, text) to authenticated;

-- ---------- statistics: daily counts for the last N days ----------
create or replace function public.admin_timeseries(days int default 30)
returns table (day date, signups bigint, works bigint, reports bigint, applications bigint)
language plpgsql stable security definer set search_path = public as $$
declare n int := least(greatest(coalesce(days, 30), 7), 180);
begin
  if not (public.has_admin_permission('audit.read') or public.has_admin_permission('moderation.manage')) then raise exception 'forbidden' using errcode = '42501'; end if;
  return query
  with d as (select generate_series(current_date - (n - 1), current_date, interval '1 day')::date as day)
  select d.day,
    (select count(*) from profiles x where x.created_at::date = d.day),
    (select count(*) from works x where x.created_at::date = d.day),
    (select count(*) from reports x where x.created_at::date = d.day),
    (select count(*) from applications x where x.created_at::date = d.day)
  from d order by d.day;
end $$;
revoke all on function public.admin_timeseries(int) from public, anon;
grant execute on function public.admin_timeseries(int) to authenticated;

-- ---------- platform settings ----------
create table if not exists public.platform_settings (
  key text primary key check (key in ('announcement', 'maintenance', 'features')),
  value jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.profiles (id) on delete set null
);
alter table public.platform_settings enable row level security;
-- public read: the app shows the announcement and honours maintenance/feature switches for everyone
drop policy if exists platform_settings_read on public.platform_settings;
create policy platform_settings_read on public.platform_settings for select to anon, authenticated using (true);
grant select (key, value, updated_at) on public.platform_settings to anon, authenticated;
-- no direct writes: only through admin_set_setting
insert into public.platform_settings (key, value) values
  ('announcement', '{"on": false, "ar": "", "en": ""}'),
  ('maintenance', '{"on": false}'),
  ('features', '{"signups": true, "messaging": true, "opportunities": true, "uploads": true}')
on conflict (key) do nothing;

create or replace function public.admin_set_setting(setting text, val jsonb)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.has_admin_permission('settings.manage') then raise exception 'forbidden' using errcode = '42501'; end if;
  if setting not in ('announcement', 'maintenance', 'features') or jsonb_typeof(val) <> 'object' then raise exception 'bad setting' using errcode = '22023'; end if;
  if setting = 'announcement' and (char_length(coalesce(val->>'ar', '')) > 280 or char_length(coalesce(val->>'en', '')) > 280) then
    raise exception 'announcement too long' using errcode = '22023'; end if;
  if setting = 'maintenance' and jsonb_typeof(val->'on') is distinct from 'boolean' then raise exception 'bad setting' using errcode = '22023'; end if;
  if setting = 'features' and exists (select 1 from jsonb_each(val) e where e.key not in ('signups', 'messaging', 'opportunities', 'uploads') or jsonb_typeof(e.value) <> 'boolean') then
    raise exception 'bad setting' using errcode = '22023'; end if;
  update platform_settings set value = val, updated_at = now(), updated_by = auth.uid() where key = setting;
  insert into moderation_log (actor_id, action, reason) values (auth.uid(), 'set_setting', left(setting || ': ' || val::text, 1000));
end $$;
revoke all on function public.admin_set_setting(text, jsonb) from public, anon;
grant execute on function public.admin_set_setting(text, jsonb) to authenticated;

-- ---------- feature switches are enforced in the database, not only hidden in the UI ----------
create or replace function public.feature_on(k text)
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select (value->>k)::boolean from platform_settings where key = 'features' and jsonb_typeof(value->k) = 'boolean'), true);
$$;
grant execute on function public.feature_on(text) to anon, authenticated;

create or replace function public.platform_feature_guard()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if not public.feature_on(tg_argv[0]) then
    raise exception 'feature paused: %', tg_argv[0] using errcode = 'P0001', hint = 'feature_paused';
  end if;
  return new;
end $$;
revoke all on function public.platform_feature_guard() from public, anon, authenticated;
drop trigger if exists feature_uploads on public.works;
create trigger feature_uploads before insert on public.works for each row execute function public.platform_feature_guard('uploads');
drop trigger if exists feature_messaging on public.messages;
create trigger feature_messaging before insert on public.messages for each row execute function public.platform_feature_guard('messaging');
drop trigger if exists feature_opportunities on public.opportunities;
create trigger feature_opportunities before insert on public.opportunities for each row execute function public.platform_feature_guard('opportunities');
drop trigger if exists feature_signups on public.profiles;
create trigger feature_signups before insert on public.profiles for each row execute function public.platform_feature_guard('signups');
