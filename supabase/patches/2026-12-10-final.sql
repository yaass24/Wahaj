-- WAHAJ patch: admin MFA (aal2), reposts, video/audio/PDF works, admin stats/security (0022). SAFE TO RE-RUN.
-- IMPORTANT: after this, admin rights require two-step verification. Enable it first in the app: Settings → Two-step verification, then sign in again.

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

-- ===== Rich media works: video, audio, PDF document (private bucket, signed URLs) =====
alter table public.works add column if not exists media_path text;
alter table public.works drop constraint if exists works_media_path_check;
alter table public.works add constraint works_media_path_check check (media_path is null or (media_path ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}\.(mp4|webm|mp3|m4a|pdf)$' and split_part(media_path, '/', 1) = owner_id::text));
alter table public.works drop constraint if exists works_kind_check;
alter table public.works add constraint works_kind_check check (
  (kind = 'image' and link_url is null and media_path is null)
  or (kind = 'text' and image_path is null and link_url is null and media_path is null and char_length(coalesce(description, '')) >= 20)
  or (kind = 'link' and media_path is null and link_url ~* '^https://[^\s/$.?#].[^\s]*$' and char_length(link_url) <= 500)
  or (kind = 'video' and media_path ~ '\.(mp4|webm)$' and link_url is null)
  or (kind = 'audio' and media_path ~ '\.(mp3|m4a)$' and link_url is null)
  or (kind = 'document' and media_path ~ '\.pdf$' and link_url is null)) not valid;
grant insert (media_path) on public.works to authenticated;
update storage.buckets set file_size_limit = 26214400,
  allowed_mime_types = array['image/jpeg', 'image/webp', 'video/mp4', 'video/webm', 'audio/mpeg', 'audio/mp4', 'application/pdf'] where id = 'works';
drop policy if exists works_images_read on storage.objects;
create policy works_images_read on storage.objects for select to anon, authenticated
  using (bucket_id = 'works' and (
    (storage.foldername(name))[1] = auth.uid()::text
    or exists (select 1 from public.works w where (w.image_path = storage.objects.name or w.media_path = storage.objects.name) and public.can_view_work(w))));

-- ===== Reposts =====
create table if not exists public.work_reposts (
  work_id uuid not null references public.works (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (work_id, user_id)
);
create index if not exists work_reposts_user on public.work_reposts (user_id, created_at desc);
create or replace function public.repost_guard()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then return new; end if;
  if exists (select 1 from works where id = new.work_id and owner_id = auth.uid()) then raise exception 'cannot repost your own work' using errcode = '22023'; end if;
  return new;
end $$;
drop trigger if exists work_reposts_guard on public.work_reposts;
create trigger work_reposts_guard before insert on public.work_reposts for each row execute function public.interaction_guard();
drop trigger if exists work_reposts_own on public.work_reposts;
create trigger work_reposts_own before insert on public.work_reposts for each row execute function public.repost_guard();
drop trigger if exists work_reposts_quota on public.work_reposts;
create trigger work_reposts_quota before insert on public.work_reposts for each row execute function public.quota_guard('user_id', '100', '1 hour');
alter table public.work_reposts enable row level security;
drop policy if exists work_reposts_select on public.work_reposts;
create policy work_reposts_select on public.work_reposts for select using (public.work_visible(work_id) and public.can_view_profile(user_id));
drop policy if exists work_reposts_insert on public.work_reposts;
create policy work_reposts_insert on public.work_reposts for insert to authenticated with check (user_id = auth.uid());
drop policy if exists work_reposts_delete on public.work_reposts;
create policy work_reposts_delete on public.work_reposts for delete to authenticated using (user_id = auth.uid());
grant select on public.work_reposts to anon, authenticated;
grant insert (work_id, user_id), delete on public.work_reposts to authenticated;
revoke execute on function public.repost_guard() from public, anon, authenticated;

alter table public.notifications drop constraint if exists notifications_kind_check;
alter table public.notifications add constraint notifications_kind_check check (kind in ('follow', 'like', 'comment', 'repost', 'verification', 'suggestion', 'application', 'application_status', 'company_verification', 'feedback_request', 'feedback_accepted', 'feedback_posted'));
drop index if exists public.notifications_repost_once;
create unique index if not exists notifications_repost_once on public.notifications (user_id, actor_id, work_id) where kind = 'repost';
create or replace function public.notify_repost()
returns trigger language plpgsql security definer set search_path = public as $$
declare owner uuid;
begin
  if tg_op = 'INSERT' then
    select owner_id into owner from works where id = new.work_id;
    if owner is not null and owner <> new.user_id then
      insert into notifications (user_id, actor_id, kind, work_id) values (owner, new.user_id, 'repost', new.work_id)
      on conflict (user_id, actor_id, work_id) where kind = 'repost' do update set created_at = now(), read_at = null;
    end if; return new;
  else
    delete from notifications where kind = 'repost' and actor_id = old.user_id and work_id = old.work_id; return old;
  end if;
end $$;
drop trigger if exists work_reposts_notify on public.work_reposts;
create trigger work_reposts_notify after insert or delete on public.work_reposts for each row execute function public.notify_repost();
revoke execute on function public.notify_repost() from public, anon, authenticated;

drop function if exists public.work_stats(uuid);
create or replace function public.work_stats(wid uuid)
returns table (likes int, comments int, liked boolean, saved boolean, reposts int, reposted boolean)
language sql stable security definer set search_path = public as $$
  select (select count(*)::int from work_likes where work_id = wid),
         (select count(*)::int from work_comments c where c.work_id = wid and c.moderation = 'active'),
         exists (select 1 from work_likes where work_id = wid and user_id = auth.uid()),
         exists (select 1 from bookmarks where work_id = wid and user_id = auth.uid()),
         (select count(*)::int from work_reposts where work_id = wid),
         exists (select 1 from work_reposts where work_id = wid and user_id = auth.uid())
  where public.work_visible(wid);
$$;
revoke execute on function public.work_stats(uuid) from public;
grant execute on function public.work_stats(uuid) to anon, authenticated;

-- ===== Admin: platform statistics (live data) and security events =====
create or replace function public.admin_platform_stats()
returns jsonb language sql stable security definer set search_path = public as $$
  select case when not (public.has_admin_permission('audit.read') or public.has_admin_permission('moderation.manage')) then null else jsonb_build_object(
    'users', (select count(*) from profiles where account_type = 'individual'),
    'users_7d', (select count(*) from profiles where account_type = 'individual' and created_at > now() - interval '7 days'),
    'companies', (select count(*) from profiles where account_type = 'company'),
    'companies_verified', (select count(*) from company_profiles where verification_status = 'verified'),
    'works', (select count(*) from works where status = 'published' and moderation = 'active'),
    'works_7d', (select count(*) from works where created_at > now() - interval '7 days'),
    'messages_7d', (select count(*) from messages where created_at > now() - interval '7 days'),
    'opportunities', (select count(*) from opportunities where status = 'published' and moderation = 'active'),
    'applications_7d', (select count(*) from applications where created_at > now() - interval '7 days'),
    'open_reports', (select count(*) from reports where status in ('open', 'in_review')),
    'pending_skill_verifications', (select count(*) from skill_verification_requests where status in ('pending_review', 'under_review')),
    'pending_company_verifications', (select count(*) from company_verification_requests where status in ('pending', 'under_review')),
    'suspended', (select count(*) from profiles where status = 'suspended')) end;
$$;
create or replace function public.admin_security_events()
returns jsonb language sql stable security definer set search_path = public as $$
  select case when not public.has_admin_permission('audit.read') then null else jsonb_build_object(
    'failed_logins_24h', (select count(*) / 2 from login_attempts where created_at > now() - interval '24 hours'), -- each failure stores a username key and an IP key
    'reports_24h', (select count(*) from reports where created_at > now() - interval '24 hours'),
    'suspensions_7d', (select count(*) from moderation_log where action = 'suspend' and created_at > now() - interval '7 days'),
    'role_changes_7d', (select count(*) from moderation_log where action in ('grant_role', 'revoke_role') and created_at > now() - interval '7 days'),
    'admins_total', (select count(distinct user_id) from admin_members),
    'admin_mfa_required', (select require_admin_mfa from security_settings where id)) end;
$$;
revoke execute on function public.admin_platform_stats(), public.admin_security_events() from public, anon;
grant execute on function public.admin_platform_stats(), public.admin_security_events() to authenticated;
