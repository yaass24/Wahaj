-- WAHAJ: ALL 2026-12-09 patches in order (0013→0020). SAFE TO RE-RUN. Supabase → SQL Editor → Run once.

-- ===== work-interactions

-- WAHAJ — 0013: likes, comments, bookmarks, boards + like/comment notifications.
create or replace function public.work_visible(wid uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select public.can_view_work(w) from works w where w.id = wid), false);
$$;
grant execute on function public.work_visible(uuid) to anon, authenticated;

create table if not exists public.work_likes (
  work_id uuid not null references public.works (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (work_id, user_id)
);
create index if not exists work_likes_user_idx on public.work_likes (user_id, created_at desc);

create table if not exists public.work_comments (
  id uuid primary key default gen_random_uuid(),
  work_id uuid not null references public.works (id) on delete cascade,
  author_id uuid not null references public.profiles (id) on delete cascade,
  body text not null check (char_length(btrim(body)) between 1 and 1000),
  moderation public.moderation_state not null default 'active',
  created_at timestamptz not null default now()
);
create index if not exists work_comments_work_idx on public.work_comments (work_id, created_at);

create table if not exists public.bookmarks (
  user_id uuid not null references public.profiles (id) on delete cascade,
  work_id uuid not null references public.works (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, work_id)
);
create table if not exists public.boards (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles (id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 60),
  is_public boolean not null default false,
  created_at timestamptz not null default now()
);
create index if not exists boards_owner_idx on public.boards (owner_id, created_at desc);
create table if not exists public.board_items (
  board_id uuid not null references public.boards (id) on delete cascade,
  work_id uuid not null references public.works (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (board_id, work_id)
);

-- Guards: visibility, blocking and quotas enforced in the DB (definer so block state stays private).
create or replace function public.interaction_guard()
returns trigger language plpgsql security definer set search_path = public as $$
declare owner uuid; n int;
begin
  if auth.uid() is null then return new; end if; -- service role / migrations
  select owner_id into owner from works where id = new.work_id;
  if owner is null or not public.work_visible(new.work_id) then raise exception 'work not available' using errcode = '42501'; end if;
  if public.is_blocked_between(auth.uid(), owner) then raise exception 'not allowed' using errcode = '42501'; end if;
  if tg_table_name = 'work_comments' then
    new.moderation := 'active'; new.author_id := auth.uid(); new.created_at := now();
    select count(*) into n from work_comments where author_id = auth.uid() and created_at > now() - interval '1 minute';
    if n >= 10 then raise exception 'too many comments, slow down' using errcode = '54000'; end if;
    select count(*) into n from work_comments where author_id = auth.uid() and created_at > now() - interval '24 hours';
    if n >= 300 then raise exception 'daily comment limit reached' using errcode = '54000'; end if;
  elsif tg_table_name = 'board_items' then
    if not exists (select 1 from boards b where b.id = new.board_id and b.owner_id = auth.uid()) then raise exception 'not allowed' using errcode = '42501'; end if;
  end if;
  return new;
end $$;
drop trigger if exists work_likes_guard on public.work_likes;
create trigger work_likes_guard before insert on public.work_likes for each row execute function public.interaction_guard();
drop trigger if exists work_comments_guard on public.work_comments;
create trigger work_comments_guard before insert on public.work_comments for each row execute function public.interaction_guard();
drop trigger if exists bookmarks_guard on public.bookmarks;
create trigger bookmarks_guard before insert on public.bookmarks for each row execute function public.interaction_guard();
drop trigger if exists board_items_guard on public.board_items;
create trigger board_items_guard before insert on public.board_items for each row execute function public.interaction_guard();

create or replace function public.comments_protect()
returns trigger language plpgsql as $$
begin
  if current_user in ('anon', 'authenticated') and not public.has_admin_permission('moderation.manage') then
    raise exception 'comments cannot be edited' using errcode = '42501';
  end if;
  return new;
end $$;
drop trigger if exists work_comments_protect on public.work_comments;
create trigger work_comments_protect before update on public.work_comments for each row execute function public.comments_protect();

-- Notifications for likes and comments.
alter table public.notifications add column if not exists work_id uuid references public.works (id) on delete cascade;
alter table public.notifications add column if not exists comment_id uuid references public.work_comments (id) on delete cascade;
alter table public.notifications drop constraint if exists notifications_kind_check;
alter table public.notifications add constraint notifications_kind_check check (kind in ('follow', 'like', 'comment'));
drop index if exists public.notifications_follow_once;
create unique index if not exists notifications_follow_once on public.notifications (user_id, actor_id) where kind = 'follow';
create or replace function public.notify_follow()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    if new.follower_id <> new.followee_id and not public.is_blocked_between(new.follower_id, new.followee_id) then
      insert into notifications (user_id, actor_id, kind) values (new.followee_id, new.follower_id, 'follow')
      on conflict (user_id, actor_id) where kind = 'follow' do update set created_at = now(), read_at = null;
    end if;
    return new;
  else
    delete from notifications where user_id = old.followee_id and actor_id = old.follower_id and kind = 'follow';
    return old;
  end if;
end $$;
create unique index if not exists notifications_like_once on public.notifications (user_id, actor_id, work_id) where kind = 'like';

create or replace function public.notify_interaction()
returns trigger language plpgsql security definer set search_path = public as $$
declare owner uuid; actor uuid;
begin
  if tg_op = 'INSERT' then
    if tg_table_name = 'work_likes' then actor := new.user_id; else actor := new.author_id; end if;
    select owner_id into owner from works where id = new.work_id;
    if owner is null or owner = actor then return new; end if;
    if tg_table_name = 'work_likes' then
      insert into notifications (user_id, actor_id, kind, work_id) values (owner, actor, 'like', new.work_id)
      on conflict (user_id, actor_id, work_id) where kind = 'like' do update set created_at = now(), read_at = null;
    else
      insert into notifications (user_id, actor_id, kind, work_id, comment_id) values (owner, actor, 'comment', new.work_id, new.id);
    end if;
    return new;
  else
    if tg_table_name = 'work_likes' then
      delete from notifications where kind = 'like' and actor_id = old.user_id and work_id = old.work_id;
    end if;
    return old;
  end if;
end $$;
drop trigger if exists work_likes_notify on public.work_likes;
create trigger work_likes_notify after insert or delete on public.work_likes for each row execute function public.notify_interaction();
drop trigger if exists work_comments_notify on public.work_comments;
create trigger work_comments_notify after insert on public.work_comments for each row execute function public.notify_interaction();

drop function if exists public.my_notifications(int);
create or replace function public.my_notifications(max_rows int default 50)
returns table (id uuid, kind text, created_at timestamptz, read_at timestamptz, actor_id uuid, actor_username text, actor_display_name text, actor_avatar_key text, i_follow_back boolean, work_id uuid, work_title text)
language sql stable security definer set search_path = public as $$
  select n.id, n.kind, n.created_at, n.read_at, p.id, p.username, p.display_name, p.avatar_key,
         exists (select 1 from user_follows f where f.follower_id = auth.uid() and f.followee_id = n.actor_id),
         n.work_id, w.title
  from notifications n join profiles p on p.id = n.actor_id left join works w on w.id = n.work_id
  where n.user_id = auth.uid() and not public.is_blocked_between(auth.uid(), n.actor_id)
    and (n.work_id is null or w.id is not null)
  order by n.created_at desc limit least(greatest(max_rows, 1), 100);
$$;

-- Read models.
create or replace function public.work_stats(wid uuid)
returns table (likes int, comments int, liked boolean, saved boolean)
language sql stable security definer set search_path = public as $$
  select (select count(*)::int from work_likes where work_id = wid),
         (select count(*)::int from work_comments c where c.work_id = wid and c.moderation = 'active'),
         exists (select 1 from work_likes where work_id = wid and user_id = auth.uid()),
         exists (select 1 from bookmarks where work_id = wid and user_id = auth.uid())
  where public.work_visible(wid);
$$;
create or replace function public.work_comments_list(wid uuid, max_rows int default 100)
returns table (id uuid, body text, created_at timestamptz, author_id uuid, author_username text, author_display_name text, author_avatar_key text, can_delete boolean)
language sql stable security definer set search_path = public as $$
  select c.id, c.body, c.created_at, p.id, p.username, p.display_name, p.avatar_key,
         (c.author_id = auth.uid() or w.owner_id = auth.uid())
  from work_comments c join works w on w.id = c.work_id join profiles p on p.id = c.author_id
  where c.work_id = wid and public.work_visible(wid) and c.moderation = 'active' and p.status = 'active'
    and (auth.uid() is null or not public.is_blocked_between(auth.uid(), c.author_id))
  order by c.created_at limit least(greatest(max_rows, 1), 200);
$$;

-- RLS
alter table public.work_likes enable row level security;
alter table public.work_comments enable row level security;
alter table public.bookmarks enable row level security;
alter table public.boards enable row level security;
alter table public.board_items enable row level security;
drop policy if exists work_likes_select on public.work_likes;
create policy work_likes_select on public.work_likes for select to authenticated using (user_id = auth.uid());
drop policy if exists work_likes_insert on public.work_likes;
create policy work_likes_insert on public.work_likes for insert to authenticated with check (user_id = auth.uid());
drop policy if exists work_likes_delete on public.work_likes;
create policy work_likes_delete on public.work_likes for delete to authenticated using (user_id = auth.uid());
drop policy if exists work_comments_select on public.work_comments;
create policy work_comments_select on public.work_comments for select using (
  author_id = auth.uid() or public.has_admin_permission('moderation.manage') or (moderation = 'active' and public.work_visible(work_id)));
drop policy if exists work_comments_insert on public.work_comments;
create policy work_comments_insert on public.work_comments for insert to authenticated with check (author_id = auth.uid());
drop policy if exists work_comments_delete on public.work_comments;
create policy work_comments_delete on public.work_comments for delete to authenticated using (
  author_id = auth.uid() or exists (select 1 from works w where w.id = work_id and w.owner_id = auth.uid()));
drop policy if exists work_comments_mod on public.work_comments;
create policy work_comments_mod on public.work_comments for update to authenticated using (public.has_admin_permission('moderation.manage')) with check (public.has_admin_permission('moderation.manage'));
drop policy if exists bookmarks_own on public.bookmarks;
create policy bookmarks_own on public.bookmarks for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists boards_select on public.boards;
create policy boards_select on public.boards for select using (owner_id = auth.uid() or (is_public and public.can_view_profile(owner_id)));
drop policy if exists boards_write on public.boards;
create policy boards_write on public.boards for all to authenticated using (owner_id = auth.uid()) with check (owner_id = auth.uid());
drop policy if exists board_items_select on public.board_items;
create policy board_items_select on public.board_items for select using (
  exists (select 1 from boards b where b.id = board_id and (b.owner_id = auth.uid() or (b.is_public and public.can_view_profile(b.owner_id)))) and public.work_visible(work_id));
drop policy if exists board_items_write on public.board_items;
create policy board_items_write on public.board_items for all to authenticated using (
  exists (select 1 from boards b where b.id = board_id and b.owner_id = auth.uid())) with check (exists (select 1 from boards b where b.id = board_id and b.owner_id = auth.uid()));

grant select, insert, delete on public.work_likes to authenticated;
grant select on public.work_comments to anon, authenticated;
grant insert (work_id, body) on public.work_comments to authenticated;
grant delete on public.work_comments to authenticated;
grant update (moderation) on public.work_comments to authenticated;
grant select, insert, delete on public.bookmarks to authenticated;
grant select on public.boards, public.board_items to anon, authenticated;
grant insert (id, name, is_public, owner_id) on public.boards to authenticated;
grant update (name, is_public) on public.boards to authenticated;
grant delete on public.boards to authenticated;
grant insert, delete on public.board_items to authenticated;
revoke execute on function public.interaction_guard(), public.notify_interaction(), public.comments_protect() from public, anon, authenticated;
revoke execute on function public.my_notifications(int) from public, anon;
grant execute on function public.my_notifications(int) to authenticated;
revoke execute on function public.work_stats(uuid), public.work_comments_list(uuid, int) from public;
grant execute on function public.work_stats(uuid), public.work_comments_list(uuid, int) to anon, authenticated;

-- Comment reports + moderation
alter table public.reports add column if not exists comment_id uuid references public.work_comments (id) on delete cascade;
alter table public.reports drop constraint if exists reports_check;
alter table public.reports add constraint reports_check check ((work_id is not null)::int + (profile_id is not null)::int + (comment_id is not null)::int = 1);
grant insert (comment_id) on public.reports to authenticated;

-- admin_moderate: + remove_comment / restore_comment
alter table public.moderation_log add column if not exists target_comment uuid;
alter table public.moderation_log drop constraint if exists moderation_log_action_check;
alter table public.moderation_log add constraint moderation_log_action_check check (action in ('suspend', 'restore', 'remove_work', 'restore_work', 'dismiss_report', 'action_report', 'remove_comment', 'restore_comment'));
drop function if exists public.admin_moderate(text, uuid, uuid, uuid, text);
create or replace function public.admin_moderate(action text, report uuid default null, target_profile uuid default null, target_work uuid default null, reason text default null, target_comment uuid default null)
returns void language plpgsql security definer set search_path = public as $$
begin
  if action in ('suspend', 'restore') then
    if not public.has_admin_permission('accounts.manage') then raise exception 'forbidden' using errcode = '42501'; end if;
    if target_profile = auth.uid() then raise exception 'cannot moderate yourself' using errcode = '22023'; end if;
    update profiles set status = case when action = 'suspend' then 'suspended'::account_status else 'active'::account_status end where id = target_profile;
  elsif action in ('remove_work', 'restore_work') then
    if not public.has_admin_permission('moderation.manage') then raise exception 'forbidden' using errcode = '42501'; end if;
    update works set moderation = case when action = 'remove_work' then 'removed'::moderation_state else 'active'::moderation_state end where id = target_work;
  elsif action in ('remove_comment', 'restore_comment') then
    if not public.has_admin_permission('moderation.manage') then raise exception 'forbidden' using errcode = '42501'; end if;
    update work_comments set moderation = case when action = 'remove_comment' then 'removed'::moderation_state else 'active'::moderation_state end where id = target_comment;
  elsif action in ('dismiss_report', 'action_report') then
    if not public.has_admin_permission('moderation.manage') then raise exception 'forbidden' using errcode = '42501'; end if;
  else raise exception 'unknown action' using errcode = '22023'; end if;
  if report is not null then
    update reports set status = case when action = 'dismiss_report' then 'dismissed'::report_status else 'actioned'::report_status end,
      handled_by = auth.uid(), handled_at = now(), resolution = left(coalesce(reason, action), 1000) where id = report;
  end if;
  insert into moderation_log (actor_id, action, target_profile, target_work, target_comment, report_id, reason) values (auth.uid(), action, target_profile, target_work, target_comment, report, left(reason, 1000));
end $$;
revoke execute on function public.admin_moderate(text, uuid, uuid, uuid, text, uuid) from public, anon;
grant execute on function public.admin_moderate(text, uuid, uuid, uuid, text, uuid) to authenticated;

-- ===== verification

-- WAHAJ — 0014: per-skill verification requests (private evidence), skill suggestion review, notifications.
create table if not exists public.skill_verification_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  user_skill_id uuid not null references public.user_skills (id) on delete cascade,
  work_id uuid references public.works (id) on delete set null,
  description text not null check (char_length(btrim(description)) between 10 and 2000),
  original_date date check (original_date <= current_date),
  evidence_path text check (evidence_path is null or evidence_path ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}\.(jpg|webp)$'),
  status public.verification_request_status not null default 'pending_review',
  decision_reason text check (char_length(decision_reason) <= 1000),
  reviewer_id uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  decided_at timestamptz,
  check (evidence_path is null or split_part(evidence_path, '/', 1) = user_id::text)
);
create unique index if not exists svr_one_open on public.skill_verification_requests (user_skill_id) where status in ('pending_review', 'under_review', 'additional_evidence_required');
create index if not exists svr_queue on public.skill_verification_requests (status, created_at);

create or replace function public.svr_guard()
returns trigger language plpgsql security definer set search_path = public as $$
declare n int;
begin
  if auth.uid() is null then return new; end if;
  if tg_op = 'INSERT' then
    new.user_id := auth.uid(); new.status := 'pending_review'; new.reviewer_id := null; new.decided_at := null; new.decision_reason := null; new.created_at := now();
    if not exists (select 1 from user_skills us where us.id = new.user_skill_id and us.user_id = auth.uid() and us.archived_at is null) then raise exception 'not your skill' using errcode = '42501'; end if;
    if exists (select 1 from user_skills us where us.id = new.user_skill_id and us.verification_status = 'verified') then raise exception 'skill already verified' using errcode = '22023'; end if;
    if new.work_id is not null and not exists (select 1 from works w where w.id = new.work_id and w.owner_id = auth.uid()) then raise exception 'evidence work must be your own' using errcode = '42501'; end if;
    select count(*) into n from skill_verification_requests where user_id = auth.uid() and created_at > now() - interval '24 hours';
    if n >= 5 then raise exception 'daily verification request limit reached' using errcode = '54000'; end if;
    update user_skills set verification_status = 'pending_review' where id = new.user_skill_id;
  else
    -- applicant may only cancel an open request
    if old.user_id = auth.uid() and not public.has_admin_permission('verification.skills') then
      if new.status <> 'cancelled' or old.status not in ('pending_review', 'additional_evidence_required') then raise exception 'not allowed' using errcode = '42501'; end if;
      update user_skills set verification_status = 'not_verified' where id = old.user_skill_id and verification_status <> 'verified';
    end if;
  end if;
  return new;
end $$;
drop trigger if exists svr_guard on public.skill_verification_requests;
create trigger svr_guard before insert or update on public.skill_verification_requests for each row execute function public.svr_guard();

-- Notifications: verification decisions and suggestion outcomes (system events; actor = reviewer).
alter table public.notifications add column if not exists detail text check (char_length(detail) <= 300);
alter table public.notifications drop constraint if exists notifications_kind_check;
alter table public.notifications add constraint notifications_kind_check check (kind in ('follow', 'like', 'comment', 'verification', 'suggestion'));

create or replace function public.admin_decide_verification(req uuid, decision text, reason text default null)
returns void language plpgsql security definer set search_path = public as $$
declare r skill_verification_requests; sname text;
begin
  if not public.has_admin_permission('verification.skills') then raise exception 'forbidden' using errcode = '42501'; end if;
  if decision not in ('under_review', 'additional_evidence_required', 'verified', 'rejected') then raise exception 'invalid decision' using errcode = '22023'; end if;
  select * into r from skill_verification_requests where id = req for update;
  if r.id is null then raise exception 'not found' using errcode = 'P0002'; end if;
  if r.user_id = auth.uid() then raise exception 'cannot review your own request' using errcode = '42501'; end if;
  if r.status not in ('pending_review', 'under_review', 'additional_evidence_required') then raise exception 'request already decided' using errcode = '22023'; end if;
  if decision in ('rejected', 'additional_evidence_required') and coalesce(btrim(reason), '') = '' then raise exception 'a reason is required' using errcode = '22023'; end if;
  update skill_verification_requests set status = decision::verification_request_status, decision_reason = left(reason, 1000), reviewer_id = auth.uid(),
    decided_at = case when decision in ('verified', 'rejected') then now() else null end where id = req;
  update user_skills set verification_status = decision::text::skill_verification_status, verified_at = case when decision = 'verified' then now() else null end where id = r.user_skill_id;
  select s.name_ar || ' / ' || s.name_en into sname from user_skills us join skills s on s.id = us.skill_id where us.id = r.user_skill_id;
  insert into notifications (user_id, actor_id, kind, detail) values (r.user_id, auth.uid(), 'verification', left(decision || '|' || coalesce(sname, ''), 300));
  insert into moderation_log (actor_id, action, target_profile, reason) values (auth.uid(), 'verify_skill', r.user_id, left(decision || ': ' || coalesce(reason, ''), 1000));
end $$;

drop function if exists public.admin_decide_suggestion(uuid, text, uuid, text, text);
create or replace function public.admin_decide_suggestion(sug uuid, decision text, cat uuid default null, p_name_ar text default null, p_name_en text default null)
returns uuid language plpgsql security definer set search_path = public as $$
declare s skill_suggestions; new_skill uuid; base text;
begin
  if not public.has_admin_permission('taxonomy.manage') then raise exception 'forbidden' using errcode = '42501'; end if;
  select * into s from skill_suggestions where id = sug for update;
  if s.id is null then raise exception 'not found' using errcode = 'P0002'; end if;
  if s.status <> 'pending' then raise exception 'already reviewed' using errcode = '22023'; end if;
  if decision = 'accepted' then
    if coalesce(cat, s.category_id) is null then raise exception 'category required' using errcode = '22023'; end if;
    select id into new_skill from skills where lower(skills.name_ar) = lower(coalesce(p_name_ar, s.name)) or lower(skills.name_en) = lower(coalesce(p_name_en, s.name)) limit 1;
    if new_skill is null then
      base := regexp_replace(lower(coalesce(p_name_en, s.name)), '[^a-z0-9]+', '-', 'g'); base := trim(both '-' from base);
      if char_length(base) < 2 then base := 'skill'; end if;
      base := left(base, 60) || '-' || substr(replace(gen_random_uuid()::text, '-', ''), 1, 6);
      insert into skills (category_id, slug, name_ar, name_en) values (coalesce(cat, s.category_id), base, left(coalesce(p_name_ar, s.name), 80), left(coalesce(p_name_en, s.name), 80)) returning id into new_skill;
      update skill_suggestions set status = 'accepted', resolved_skill_id = new_skill, reviewed_by = auth.uid(), reviewed_at = now() where id = sug;
    else
      update skill_suggestions set status = 'merged', resolved_skill_id = new_skill, reviewed_by = auth.uid(), reviewed_at = now() where id = sug;
    end if;
  elsif decision = 'rejected' then
    update skill_suggestions set status = 'rejected', reviewed_by = auth.uid(), reviewed_at = now() where id = sug;
  else raise exception 'invalid decision' using errcode = '22023'; end if;
  insert into notifications (user_id, actor_id, kind, detail) values (s.user_id, auth.uid(), 'suggestion', left(decision || '|' || s.name, 300));
  return new_skill;
end $$;

alter table public.moderation_log drop constraint if exists moderation_log_action_check;
alter table public.moderation_log add constraint moderation_log_action_check check (action in ('suspend', 'restore', 'remove_work', 'restore_work', 'dismiss_report', 'action_report', 'remove_comment', 'restore_comment', 'verify_skill', 'verify_company', 'remove_opportunity'));

drop function if exists public.my_notifications(int);
create or replace function public.my_notifications(max_rows int default 50)
returns table (id uuid, kind text, created_at timestamptz, read_at timestamptz, actor_id uuid, actor_username text, actor_display_name text, actor_avatar_key text, i_follow_back boolean, work_id uuid, work_title text, detail text)
language sql stable security definer set search_path = public as $$
  select n.id, n.kind, n.created_at, n.read_at, p.id, p.username, p.display_name, p.avatar_key,
         exists (select 1 from user_follows f where f.follower_id = auth.uid() and f.followee_id = n.actor_id),
         n.work_id, w.title, n.detail
  from notifications n join profiles p on p.id = n.actor_id left join works w on w.id = n.work_id
  where n.user_id = auth.uid() and (n.kind in ('verification', 'suggestion') or not public.is_blocked_between(auth.uid(), n.actor_id))
    and (n.work_id is null or w.id is not null)
  order by n.created_at desc limit least(greatest(max_rows, 1), 100);
$$;
create or replace function public.unread_notification_count()
returns int language sql stable security definer set search_path = public as $$
  select count(*)::int from notifications n where n.user_id = auth.uid() and n.read_at is null
    and (n.kind in ('verification', 'suggestion') or not public.is_blocked_between(auth.uid(), n.actor_id));
$$;

-- Private evidence bucket: owner uploads; owner + skill reviewers read.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('evidence', 'evidence', false, 5242880, array['image/jpeg', 'image/webp'])
on conflict (id) do update set public = false, file_size_limit = 5242880, allowed_mime_types = array['image/jpeg', 'image/webp'];
drop policy if exists evidence_upload on storage.objects;
create policy evidence_upload on storage.objects for insert to authenticated
  with check (bucket_id = 'evidence' and (storage.foldername(name))[1] = auth.uid()::text and public.is_active_user());
drop policy if exists evidence_read on storage.objects;
create policy evidence_read on storage.objects for select to authenticated
  using (bucket_id = 'evidence' and ((storage.foldername(name))[1] = auth.uid()::text or public.has_admin_permission('verification.skills')));
drop policy if exists evidence_delete on storage.objects;
create policy evidence_delete on storage.objects for delete to authenticated
  using (bucket_id = 'evidence' and (storage.foldername(name))[1] = auth.uid()::text);

alter table public.skill_verification_requests enable row level security;
drop policy if exists svr_select on public.skill_verification_requests;
create policy svr_select on public.skill_verification_requests for select to authenticated using (user_id = auth.uid() or public.has_admin_permission('verification.skills'));
drop policy if exists svr_insert on public.skill_verification_requests;
create policy svr_insert on public.skill_verification_requests for insert to authenticated with check (user_id = auth.uid() and public.is_active_user());
drop policy if exists svr_cancel on public.skill_verification_requests;
create policy svr_cancel on public.skill_verification_requests for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
grant select on public.skill_verification_requests to authenticated;
grant insert (id, user_id, user_skill_id, work_id, description, original_date, evidence_path) on public.skill_verification_requests to authenticated;
grant update (status) on public.skill_verification_requests to authenticated;
revoke execute on function public.svr_guard() from public, anon, authenticated;
revoke execute on function public.admin_decide_verification(uuid, text, text), public.admin_decide_suggestion(uuid, text, uuid, text, text), public.my_notifications(int), public.unread_notification_count() from public, anon;
grant execute on function public.admin_decide_verification(uuid, text, text), public.admin_decide_suggestion(uuid, text, uuid, text, text), public.my_notifications(int), public.unread_notification_count() to authenticated;

-- ===== companies

-- WAHAJ — 0015: company profiles + verification, opportunities, applications, notifications.
create table if not exists public.company_profiles (
  profile_id uuid primary key references public.profiles (id) on delete cascade,
  legal_name text check (char_length(legal_name) <= 160),
  industry text check (char_length(industry) <= 80),
  website text check (website is null or website ~* '^https://[a-z0-9.-]+\.[a-z]{2,}(/.*)?$'),
  city text check (char_length(city) <= 80),
  description text check (char_length(description) <= 2000),
  verification_status public.company_verification_status not null default 'unverified',
  verified_at timestamptz,
  updated_at timestamptz not null default now()
);
create or replace function public.company_profiles_guard()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then return new; end if;
  if tg_op = 'INSERT' then
    if new.profile_id <> auth.uid() or not exists (select 1 from profiles where id = auth.uid() and account_type = 'company') then raise exception 'company accounts only' using errcode = '42501'; end if;
    new.verification_status := 'unverified'; new.verified_at := null;
  elsif coalesce(current_setting('wahaj.trusted', true), '') <> 'on' and not public.has_admin_permission('verification.companies') and (new.verification_status is distinct from old.verification_status or new.verified_at is distinct from old.verified_at) then
    raise exception 'verification is managed by administrators' using errcode = '42501';
  end if;
  new.updated_at := now(); return new;
end $$;
drop trigger if exists company_profiles_guard on public.company_profiles;
create trigger company_profiles_guard before insert or update on public.company_profiles for each row execute function public.company_profiles_guard();

create or replace function public.is_verified_company(cid uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from company_profiles c join profiles p on p.id = c.profile_id where c.profile_id = cid and c.verification_status = 'verified' and p.status = 'active');
$$;
grant execute on function public.is_verified_company(uuid) to anon, authenticated;

create table if not exists public.company_verification_requests (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.profiles (id) on delete cascade,
  registration_number text not null check (char_length(btrim(registration_number)) between 3 and 60),
  contact_name text not null check (char_length(btrim(contact_name)) between 2 and 120),
  contact_email text not null check (contact_email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$' and char_length(contact_email) <= 200),
  note text check (char_length(note) <= 1000),
  document_path text check (document_path is null or document_path ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}\.(jpg|webp)$'),
  status public.company_request_status not null default 'pending',
  decision_reason text check (char_length(decision_reason) <= 1000),
  reviewer_id uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  decided_at timestamptz,
  check (document_path is null or split_part(document_path, '/', 1) = company_id::text)
);
create unique index if not exists cvr_one_open on public.company_verification_requests (company_id) where status in ('pending', 'under_review', 'additional_information_required');
create or replace function public.cvr_guard()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then return new; end if;
  if tg_op = 'INSERT' then
    new.company_id := auth.uid(); new.status := 'pending'; new.reviewer_id := null; new.decided_at := null; new.decision_reason := null;
    if not exists (select 1 from company_profiles where profile_id = auth.uid()) then raise exception 'complete your company profile first' using errcode = '22023'; end if;
    if exists (select 1 from company_profiles where profile_id = auth.uid() and verification_status = 'verified') then raise exception 'already verified' using errcode = '22023'; end if;
    perform set_config('wahaj.trusted', 'on', true);
    update company_profiles set verification_status = 'pending' where profile_id = auth.uid();
    perform set_config('wahaj.trusted', 'off', true);
  elsif not public.has_admin_permission('verification.companies') then
    if new.status <> 'cancelled' or old.status not in ('pending', 'additional_information_required') then raise exception 'not allowed' using errcode = '42501'; end if;
    perform set_config('wahaj.trusted', 'on', true);
    update company_profiles set verification_status = 'unverified' where profile_id = old.company_id and verification_status <> 'verified';
    perform set_config('wahaj.trusted', 'off', true);
  end if;
  return new;
end $$;
drop trigger if exists cvr_guard on public.company_verification_requests;
create trigger cvr_guard before insert or update on public.company_verification_requests for each row execute function public.cvr_guard();

create table if not exists public.opportunities (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.profiles (id) on delete cascade,
  title text not null check (char_length(btrim(title)) between 3 and 140),
  description text not null check (char_length(btrim(description)) between 20 and 5000),
  type public.opportunity_type not null,
  arrangement public.work_arrangement not null default 'on_site',
  location text check (char_length(location) <= 120),
  deadline date,
  status public.opportunity_status not null default 'draft',
  moderation public.moderation_state not null default 'active',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists opps_feed on public.opportunities (created_at desc) where status = 'published' and moderation = 'active';
create index if not exists opps_company on public.opportunities (company_id, created_at desc);
create or replace function public.opportunities_guard()
returns trigger language plpgsql security definer set search_path = public as $$
declare n int;
begin
  if auth.uid() is null then return new; end if;
  if tg_op = 'INSERT' then
    new.company_id := auth.uid(); new.moderation := 'active';
    if not exists (select 1 from profiles where id = auth.uid() and account_type = 'company' and status = 'active') then raise exception 'company accounts only' using errcode = '42501'; end if;
    select count(*) into n from opportunities where company_id = auth.uid() and created_at > now() - interval '24 hours';
    if n >= 20 then raise exception 'daily opportunity limit reached' using errcode = '54000'; end if;
  else
    if not public.has_admin_permission('moderation.manage') and (new.moderation is distinct from old.moderation or new.company_id is distinct from old.company_id) then raise exception 'not allowed' using errcode = '42501'; end if;
  end if;
  if new.status = 'published' and not public.is_verified_company(new.company_id) then raise exception 'only verified companies can publish opportunities' using errcode = '42501'; end if;
  if new.status = 'published' and new.deadline is not null and new.deadline < current_date then raise exception 'deadline is in the past' using errcode = '22023'; end if;
  new.updated_at := now(); return new;
end $$;
drop trigger if exists opportunities_guard on public.opportunities;
create trigger opportunities_guard before insert or update on public.opportunities for each row execute function public.opportunities_guard();

create table if not exists public.applications (
  id uuid primary key default gen_random_uuid(),
  opportunity_id uuid not null references public.opportunities (id) on delete cascade,
  applicant_id uuid not null references public.profiles (id) on delete cascade,
  cover_note text not null check (char_length(btrim(cover_note)) between 10 and 2000),
  work_id uuid references public.works (id) on delete set null,
  status public.application_status not null default 'submitted',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (opportunity_id, applicant_id)
);
create index if not exists apps_opp on public.applications (opportunity_id, created_at);
create or replace function public.applications_guard()
returns trigger language plpgsql security definer set search_path = public as $$
declare o opportunities;
begin
  if auth.uid() is null then return new; end if;
  if tg_op = 'INSERT' then
    new.applicant_id := auth.uid(); new.status := 'submitted';
    select * into o from opportunities where id = new.opportunity_id;
    if o.id is null or o.status <> 'published' or o.moderation <> 'active' then raise exception 'opportunity not open' using errcode = '22023'; end if;
    if o.deadline is not null and o.deadline < current_date then raise exception 'deadline has passed' using errcode = '22023'; end if;
    if not exists (select 1 from profiles where id = auth.uid() and account_type = 'individual' and status = 'active') then raise exception 'individual accounts only' using errcode = '42501'; end if;
    if public.is_blocked_between(auth.uid(), o.company_id) then raise exception 'not allowed' using errcode = '42501'; end if;
    if new.work_id is not null and not exists (select 1 from works where id = new.work_id and owner_id = auth.uid()) then raise exception 'attached work must be your own' using errcode = '42501'; end if;
  else
    if new.opportunity_id <> old.opportunity_id or new.applicant_id <> old.applicant_id or new.cover_note <> old.cover_note then raise exception 'not allowed' using errcode = '42501'; end if;
    if old.applicant_id = auth.uid() then
      if new.status <> 'withdrawn' or old.status in ('accepted', 'rejected', 'withdrawn') then raise exception 'you can only withdraw an open application' using errcode = '42501'; end if;
    elsif exists (select 1 from opportunities where id = old.opportunity_id and company_id = auth.uid()) then
      if new.status not in ('under_review', 'shortlisted', 'accepted', 'rejected') or old.status = 'withdrawn' then raise exception 'invalid status' using errcode = '22023'; end if;
    else raise exception 'not allowed' using errcode = '42501'; end if;
  end if;
  new.updated_at := now(); return new;
end $$;
drop trigger if exists applications_guard on public.applications;
create trigger applications_guard before insert or update on public.applications for each row execute function public.applications_guard();

-- Notifications
alter table public.notifications add column if not exists opportunity_id uuid references public.opportunities (id) on delete cascade;
alter table public.notifications drop constraint if exists notifications_kind_check;
alter table public.notifications add constraint notifications_kind_check check (kind in ('follow', 'like', 'comment', 'verification', 'suggestion', 'application', 'application_status', 'company_verification'));
create or replace function public.notify_application()
returns trigger language plpgsql security definer set search_path = public as $$
declare cid uuid;
begin
  select company_id into cid from opportunities where id = new.opportunity_id;
  if tg_op = 'INSERT' then
    insert into notifications (user_id, actor_id, kind, opportunity_id) values (cid, new.applicant_id, 'application', new.opportunity_id);
  elsif new.status is distinct from old.status and new.status <> 'withdrawn' then
    insert into notifications (user_id, actor_id, kind, opportunity_id, detail) values (new.applicant_id, cid, 'application_status', new.opportunity_id, new.status::text);
  end if;
  return new;
end $$;
drop trigger if exists applications_notify on public.applications;
create trigger applications_notify after insert or update on public.applications for each row execute function public.notify_application();

create or replace function public.admin_decide_company(req uuid, decision text, reason text default null)
returns void language plpgsql security definer set search_path = public as $$
declare r company_verification_requests;
begin
  if not public.has_admin_permission('verification.companies') then raise exception 'forbidden' using errcode = '42501'; end if;
  if decision not in ('under_review', 'additional_information_required', 'verified', 'rejected') then raise exception 'invalid decision' using errcode = '22023'; end if;
  select * into r from company_verification_requests where id = req for update;
  if r.id is null then raise exception 'not found' using errcode = 'P0002'; end if;
  if r.company_id = auth.uid() then raise exception 'cannot review your own company' using errcode = '42501'; end if;
  if r.status not in ('pending', 'under_review', 'additional_information_required') then raise exception 'request already decided' using errcode = '22023'; end if;
  if decision in ('rejected', 'additional_information_required') and coalesce(btrim(reason), '') = '' then raise exception 'a reason is required' using errcode = '22023'; end if;
  update company_verification_requests set status = decision::company_request_status, decision_reason = left(reason, 1000), reviewer_id = auth.uid(), decided_at = case when decision in ('verified', 'rejected') then now() end where id = req;
  update company_profiles set verification_status = decision::text::company_verification_status, verified_at = case when decision = 'verified' then now() end where profile_id = r.company_id;
  insert into notifications (user_id, actor_id, kind, detail) values (r.company_id, auth.uid(), 'company_verification', decision);
  insert into moderation_log (actor_id, action, target_profile, reason) values (auth.uid(), 'verify_company', r.company_id, left(decision || ': ' || coalesce(reason, ''), 1000));
end $$;
create or replace function public.admin_remove_opportunity(opp uuid, reason text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.has_admin_permission('moderation.manage') then raise exception 'forbidden' using errcode = '42501'; end if;
  if coalesce(btrim(reason), '') = '' then raise exception 'a reason is required' using errcode = '22023'; end if;
  update opportunities set moderation = 'removed' where id = opp;
  insert into moderation_log (actor_id, action, reason) values (auth.uid(), 'remove_opportunity', left(opp::text || ': ' || reason, 1000));
end $$;

drop function if exists public.my_notifications(int);
create or replace function public.my_notifications(max_rows int default 50)
returns table (id uuid, kind text, created_at timestamptz, read_at timestamptz, actor_id uuid, actor_username text, actor_display_name text, actor_avatar_key text, i_follow_back boolean, work_id uuid, work_title text, detail text, opportunity_id uuid, opportunity_title text)
language sql stable security definer set search_path = public as $$
  select n.id, n.kind, n.created_at, n.read_at, p.id, p.username, p.display_name, p.avatar_key,
         exists (select 1 from user_follows f where f.follower_id = auth.uid() and f.followee_id = n.actor_id),
         n.work_id, w.title, n.detail, n.opportunity_id, o.title
  from notifications n join profiles p on p.id = n.actor_id left join works w on w.id = n.work_id left join opportunities o on o.id = n.opportunity_id
  where n.user_id = auth.uid() and (n.kind in ('verification', 'suggestion', 'company_verification') or not public.is_blocked_between(auth.uid(), n.actor_id))
    and (n.work_id is null or w.id is not null)
  order by n.created_at desc limit least(greatest(max_rows, 1), 100);
$$;
create or replace function public.unread_notification_count()
returns int language sql stable security definer set search_path = public as $$
  select count(*)::int from notifications n where n.user_id = auth.uid() and n.read_at is null
    and (n.kind in ('verification', 'suggestion', 'company_verification') or not public.is_blocked_between(auth.uid(), n.actor_id));
$$;

-- Storage: private company documents
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('company-docs', 'company-docs', false, 5242880, array['image/jpeg', 'image/webp'])
on conflict (id) do update set public = false, file_size_limit = 5242880, allowed_mime_types = array['image/jpeg', 'image/webp'];
drop policy if exists company_docs_upload on storage.objects;
create policy company_docs_upload on storage.objects for insert to authenticated with check (bucket_id = 'company-docs' and (storage.foldername(name))[1] = auth.uid()::text and public.is_active_user());
drop policy if exists company_docs_read on storage.objects;
create policy company_docs_read on storage.objects for select to authenticated using (bucket_id = 'company-docs' and ((storage.foldername(name))[1] = auth.uid()::text or public.has_admin_permission('verification.companies')));
drop policy if exists company_docs_delete on storage.objects;
create policy company_docs_delete on storage.objects for delete to authenticated using (bucket_id = 'company-docs' and (storage.foldername(name))[1] = auth.uid()::text);

-- RLS + grants
alter table public.company_profiles enable row level security;
alter table public.company_verification_requests enable row level security;
alter table public.opportunities enable row level security;
alter table public.applications enable row level security;
drop policy if exists company_profiles_select on public.company_profiles;
create policy company_profiles_select on public.company_profiles for select using (public.can_view_profile(profile_id));
drop policy if exists company_profiles_insert on public.company_profiles;
create policy company_profiles_insert on public.company_profiles for insert to authenticated with check (profile_id = auth.uid());
drop policy if exists company_profiles_update on public.company_profiles;
create policy company_profiles_update on public.company_profiles for update to authenticated using (profile_id = auth.uid() or public.has_admin_permission('verification.companies')) with check (profile_id = auth.uid() or public.has_admin_permission('verification.companies'));
drop policy if exists cvr_select on public.company_verification_requests;
create policy cvr_select on public.company_verification_requests for select to authenticated using (company_id = auth.uid() or public.has_admin_permission('verification.companies'));
drop policy if exists cvr_insert on public.company_verification_requests;
create policy cvr_insert on public.company_verification_requests for insert to authenticated with check (company_id = auth.uid() and public.is_active_user());
drop policy if exists cvr_cancel on public.company_verification_requests;
create policy cvr_cancel on public.company_verification_requests for update to authenticated using (company_id = auth.uid()) with check (company_id = auth.uid());
drop policy if exists opps_select on public.opportunities;
create policy opps_select on public.opportunities for select using (
  company_id = auth.uid() or public.has_admin_permission('moderation.manage')
  or (status in ('published', 'closed') and moderation = 'active' and public.can_view_profile(company_id)));
drop policy if exists opps_insert on public.opportunities;
create policy opps_insert on public.opportunities for insert to authenticated with check (company_id = auth.uid());
drop policy if exists opps_update on public.opportunities;
create policy opps_update on public.opportunities for update to authenticated using (company_id = auth.uid()) with check (company_id = auth.uid());
drop policy if exists opps_delete on public.opportunities;
create policy opps_delete on public.opportunities for delete to authenticated using (company_id = auth.uid() and status = 'draft');
drop policy if exists apps_select on public.applications;
create policy apps_select on public.applications for select to authenticated using (
  applicant_id = auth.uid() or exists (select 1 from opportunities o where o.id = opportunity_id and o.company_id = auth.uid()));
drop policy if exists apps_insert on public.applications;
create policy apps_insert on public.applications for insert to authenticated with check (applicant_id = auth.uid());
drop policy if exists apps_update on public.applications;
create policy apps_update on public.applications for update to authenticated using (
  applicant_id = auth.uid() or exists (select 1 from opportunities o where o.id = opportunity_id and o.company_id = auth.uid()));

grant select on public.company_profiles to anon, authenticated;
grant insert (profile_id, legal_name, industry, website, city, description) on public.company_profiles to authenticated;
grant update (legal_name, industry, website, city, description) on public.company_profiles to authenticated;
grant select on public.company_verification_requests to authenticated;
grant insert (id, company_id, registration_number, contact_name, contact_email, note, document_path) on public.company_verification_requests to authenticated;
grant update (status) on public.company_verification_requests to authenticated;
grant select on public.opportunities to anon, authenticated;
grant insert (id, company_id, title, description, type, arrangement, location, deadline, status) on public.opportunities to authenticated;
grant update (title, description, type, arrangement, location, deadline, status) on public.opportunities to authenticated;
grant delete on public.opportunities to authenticated;
grant select on public.applications to authenticated;
grant insert (id, opportunity_id, applicant_id, cover_note, work_id) on public.applications to authenticated;
grant update (status) on public.applications to authenticated;
revoke execute on function public.company_profiles_guard(), public.cvr_guard(), public.opportunities_guard(), public.applications_guard(), public.notify_application() from public, anon, authenticated;
revoke execute on function public.admin_decide_company(uuid, text, text), public.admin_remove_opportunity(uuid, text), public.my_notifications(int), public.unread_notification_count() from public, anon;
grant execute on function public.admin_decide_company(uuid, text, text), public.admin_remove_opportunity(uuid, text), public.my_notifications(int), public.unread_notification_count() to authenticated;

-- ===== admin-portal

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

-- ===== drafts

-- WAHAJ — 0017: work drafts (owner-only until published), more profile languages.
alter table public.works add column if not exists status public.work_status not null default 'published';
create index if not exists works_owner_status on public.works (owner_id, status);
create or replace function public.can_view_work(w public.works)
returns boolean language sql stable security definer set search_path = public as $$
  select w.owner_id = auth.uid()
      or public.has_admin_permission('moderation.manage')
      or (w.status = 'published' and w.visibility = 'public' and w.moderation = 'active' and public.can_view_profile(w.owner_id));
$$;
grant insert (status) on public.works to authenticated;
grant update (status) on public.works to authenticated;
insert into public.languages (code, name_ar, name_en) values
  ('fr','الفرنسية','French'),('es','الإسبانية','Spanish'),('de','الألمانية','German'),('tr','التركية','Turkish'),('ur','الأردية','Urdu'),
  ('hi','الهندية','Hindi'),('fa','الفارسية','Persian'),('zh','الصينية','Chinese'),('ja','اليابانية','Japanese'),('ko','الكورية','Korean'),
  ('id','الإندونيسية','Indonesian'),('tl','الفلبينية','Filipino'),('bn','البنغالية','Bengali'),('ru','الروسية','Russian'),('it','الإيطالية','Italian')
on conflict do nothing;

-- ===== media-talent

-- WAHAJ — 0018: text/link works, profile cover image, company saved candidates.
alter table public.works add column if not exists kind public.media_kind not null default 'image';
alter table public.works add column if not exists link_url text;
alter table public.works drop constraint if exists works_kind_check;
alter table public.works add constraint works_kind_check check (
  (kind = 'image' and link_url is null)
  or (kind = 'text' and image_path is null and link_url is null and char_length(coalesce(description, '')) >= 20)
  or (kind = 'link' and link_url ~* '^https://[^\s/$.?#].[^\s]*$' and char_length(link_url) <= 500)) not valid;
grant insert (kind, link_url) on public.works to authenticated;
grant update (link_url) on public.works to authenticated;

alter table public.profiles add column if not exists cover_key text check (cover_key is null or cover_key ~ '^[0-9a-f-]{36}/cover-[0-9a-f-]{36}\.(jpg|webp)$');
alter table public.profiles drop constraint if exists profiles_cover_owner;
alter table public.profiles add constraint profiles_cover_owner check (cover_key is null or split_part(cover_key, '/', 1) = id::text);
grant update (cover_key) on public.profiles to authenticated;

create table if not exists public.saved_candidates (
  company_id uuid not null references public.profiles (id) on delete cascade,
  candidate_id uuid not null references public.profiles (id) on delete cascade,
  note text check (char_length(note) <= 500),
  created_at timestamptz not null default now(),
  primary key (company_id, candidate_id)
);
create or replace function public.saved_candidates_guard()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then return new; end if;
  if not exists (select 1 from profiles where id = auth.uid() and account_type = 'company' and status = 'active') then raise exception 'company accounts only' using errcode = '42501'; end if;
  if not exists (select 1 from profiles where id = new.candidate_id and account_type = 'individual') or public.is_blocked_between(auth.uid(), new.candidate_id) then raise exception 'not allowed' using errcode = '42501'; end if;
  new.company_id := auth.uid(); return new;
end $$;
drop trigger if exists saved_candidates_guard on public.saved_candidates;
create trigger saved_candidates_guard before insert on public.saved_candidates for each row execute function public.saved_candidates_guard();
alter table public.saved_candidates enable row level security;
drop policy if exists saved_candidates_own on public.saved_candidates;
create policy saved_candidates_own on public.saved_candidates for all to authenticated using (company_id = auth.uid()) with check (company_id = auth.uid());
grant select, insert, delete on public.saved_candidates to authenticated;
grant update (note) on public.saved_candidates to authenticated;
revoke execute on function public.saved_candidates_guard() from public, anon, authenticated;

-- Talent discovery: search individuals by skill (verified first), respecting blocks/visibility.
create or replace function public.search_talent(skill uuid default null, q text default '', verified_only boolean default false, max_rows int default 40)
returns table (id uuid, username text, display_name text, headline text, avatar_key text, skill_name_ar text, skill_name_en text, level text, verified boolean)
language sql stable security definer set search_path = public as $$
  select distinct on (p.id) p.id, p.username::text, p.display_name, p.headline, p.avatar_key, s.name_ar, s.name_en, us.level::text, us.verification_status = 'verified'
  from profiles p join user_skills us on us.user_id = p.id and us.archived_at is null join skills s on s.id = us.skill_id
  where p.account_type = 'individual' and p.status = 'active' and auth.uid() is not null
    and not public.is_blocked_between(auth.uid(), p.id)
    and (skill is null or us.skill_id = skill)
    and (not verified_only or us.verification_status = 'verified')
    and (coalesce(btrim(q), '') = '' or public.normalize_search(p.display_name) like '%' || public.normalize_search(btrim(q)) || '%' or p.username ilike '%' || ltrim(btrim(q), '@') || '%' or public.normalize_search(s.name_ar || ' ' || s.name_en) like '%' || public.normalize_search(btrim(q)) || '%')
  order by p.id, (us.verification_status = 'verified') desc
  limit least(greatest(max_rows, 1), 100);
$$;
revoke execute on function public.search_talent(uuid, text, boolean, int) from public, anon;
grant execute on function public.search_talent(uuid, text, boolean, int) to authenticated;

-- ===== reviews

-- WAHAJ — 0019: recommendations & reviews with prior-dealings check and talent consent.
create or replace function public.have_prior_dealings(a uuid, b uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from conversation_members m1 join conversation_members m2 on m2.conversation_id = m1.conversation_id
                 join messages msg on msg.conversation_id = m1.conversation_id
                 where m1.user_id = a and m2.user_id = b)
      or exists (select 1 from applications ap join opportunities o on o.id = ap.opportunity_id
                 where (ap.applicant_id = a and o.company_id = b) or (ap.applicant_id = b and o.company_id = a));
$$;
revoke execute on function public.have_prior_dealings(uuid, uuid) from public, anon, authenticated;

create table if not exists public.feedback_requests (
  id uuid primary key default gen_random_uuid(),
  kind public.permission_request_kind not null,
  author_id uuid not null references public.profiles (id) on delete cascade,
  subject_id uuid not null references public.profiles (id) on delete cascade,
  message text check (char_length(message) <= 500),
  status public.permission_request_status not null default 'pending',
  created_at timestamptz not null default now(),
  decided_at timestamptz,
  check (author_id <> subject_id)
);
create unique index if not exists feedback_req_open on public.feedback_requests (author_id, subject_id, kind) where status in ('pending', 'accepted');
create table if not exists public.feedback (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null unique references public.feedback_requests (id) on delete cascade,
  kind public.permission_request_kind not null,
  author_id uuid not null references public.profiles (id) on delete cascade,
  subject_id uuid not null references public.profiles (id) on delete cascade,
  body text not null check (char_length(btrim(body)) between 20 and 1500),
  rating smallint check (rating between 1 and 5),
  hidden_by_subject boolean not null default false,
  moderation public.moderation_state not null default 'active',
  created_at timestamptz not null default now(),
  check ((kind = 'review') = (rating is not null))
);
create index if not exists feedback_subject on public.feedback (subject_id, created_at desc);

create or replace function public.feedback_requests_guard()
returns trigger language plpgsql security definer set search_path = public as $$
declare n int;
begin
  if auth.uid() is null then return new; end if;
  if tg_op = 'INSERT' then
    new.author_id := auth.uid(); new.status := 'pending'; new.decided_at := null;
    if not public.is_active_user() or public.is_blocked_between(auth.uid(), new.subject_id) then raise exception 'not allowed' using errcode = '42501'; end if;
    if not public.have_prior_dealings(auth.uid(), new.subject_id) then raise exception 'you need prior dealings (a conversation or an application) first' using errcode = '42501'; end if;
    select count(*) into n from feedback_requests where author_id = auth.uid() and created_at > now() - interval '24 hours';
    if n >= 10 then raise exception 'daily request limit reached' using errcode = '54000'; end if;
  else
    if new.author_id <> old.author_id or new.subject_id <> old.subject_id or new.kind <> old.kind then raise exception 'not allowed' using errcode = '42501'; end if;
    if old.subject_id = auth.uid() and old.status = 'pending' and new.status in ('accepted', 'rejected') then new.decided_at := now();
    elsif old.author_id = auth.uid() and old.status in ('pending', 'accepted') and new.status = 'cancelled' then new.decided_at := now();
    elsif coalesce(current_setting('wahaj.trusted', true), '') = 'on' then null;
    else raise exception 'not allowed' using errcode = '42501'; end if;
  end if;
  return new;
end $$;
drop trigger if exists feedback_requests_guard on public.feedback_requests;
create trigger feedback_requests_guard before insert or update on public.feedback_requests for each row execute function public.feedback_requests_guard();

create or replace function public.feedback_guard()
returns trigger language plpgsql security definer set search_path = public as $$
declare r feedback_requests;
begin
  if auth.uid() is null then return new; end if;
  if tg_op = 'INSERT' then
    select * into r from feedback_requests where id = new.request_id for update;
    if r.id is null or r.author_id <> auth.uid() or r.status <> 'accepted' then raise exception 'the talent must accept your request first' using errcode = '42501'; end if;
    new.author_id := r.author_id; new.subject_id := r.subject_id; new.kind := r.kind; new.hidden_by_subject := false; new.moderation := 'active';
    perform set_config('wahaj.trusted', 'on', true);
    update feedback_requests set status = 'completed' where id = r.id;
    perform set_config('wahaj.trusted', 'off', true);
  else
    if old.subject_id = auth.uid() and new.body = old.body and new.rating is not distinct from old.rating and new.moderation = old.moderation then null; -- subject may hide/unhide only
    elsif public.has_admin_permission('moderation.manage') and new.body = old.body then null;
    else raise exception 'not allowed' using errcode = '42501'; end if;
  end if;
  return new;
end $$;
drop trigger if exists feedback_guard on public.feedback;
create trigger feedback_guard before insert or update on public.feedback for each row execute function public.feedback_guard();

-- Notifications
alter table public.notifications drop constraint if exists notifications_kind_check;
alter table public.notifications add constraint notifications_kind_check check (kind in ('follow', 'like', 'comment', 'verification', 'suggestion', 'application', 'application_status', 'company_verification', 'feedback_request', 'feedback_accepted', 'feedback_posted'));
create or replace function public.notify_feedback()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if tg_table_name = 'feedback_requests' then
    if tg_op = 'INSERT' then insert into notifications (user_id, actor_id, kind, detail) values (new.subject_id, new.author_id, 'feedback_request', new.kind::text);
    elsif new.status = 'accepted' and old.status = 'pending' then insert into notifications (user_id, actor_id, kind, detail) values (new.author_id, new.subject_id, 'feedback_accepted', new.kind::text); end if;
  else
    insert into notifications (user_id, actor_id, kind, detail) values (new.subject_id, new.author_id, 'feedback_posted', new.kind::text);
  end if;
  return new;
end $$;
drop trigger if exists feedback_requests_notify on public.feedback_requests;
create trigger feedback_requests_notify after insert or update on public.feedback_requests for each row execute function public.notify_feedback();
drop trigger if exists feedback_notify on public.feedback;
create trigger feedback_notify after insert on public.feedback for each row execute function public.notify_feedback();

alter table public.reports add column if not exists feedback_id uuid references public.feedback (id) on delete cascade;
alter table public.reports drop constraint if exists reports_check;
alter table public.reports add constraint reports_check check ((work_id is not null)::int + (profile_id is not null)::int + (comment_id is not null)::int + (feedback_id is not null)::int = 1);
grant insert (feedback_id) on public.reports to authenticated;

create or replace function public.profile_feedback(target uuid)
returns table (id uuid, kind text, body text, rating smallint, created_at timestamptz, author_username text, author_display_name text, author_avatar_key text, hidden boolean)
language sql stable security definer set search_path = public as $$
  select f.id, f.kind::text, f.body, f.rating, f.created_at, p.username::text, p.display_name, p.avatar_key, f.hidden_by_subject
  from feedback f join profiles p on p.id = f.author_id
  where f.subject_id = target and f.moderation = 'active' and p.status = 'active' and public.can_view_profile(target)
    and (not f.hidden_by_subject or f.subject_id = auth.uid())
    and (auth.uid() is null or not public.is_blocked_between(auth.uid(), f.author_id))
  order by f.created_at desc limit 50;
$$;

alter table public.feedback_requests enable row level security;
alter table public.feedback enable row level security;
drop policy if exists fr_select on public.feedback_requests;
create policy fr_select on public.feedback_requests for select to authenticated using (author_id = auth.uid() or subject_id = auth.uid());
drop policy if exists fr_insert on public.feedback_requests;
create policy fr_insert on public.feedback_requests for insert to authenticated with check (author_id = auth.uid());
drop policy if exists fr_update on public.feedback_requests;
create policy fr_update on public.feedback_requests for update to authenticated using (author_id = auth.uid() or subject_id = auth.uid());
drop policy if exists fb_select on public.feedback;
create policy fb_select on public.feedback for select to authenticated using (author_id = auth.uid() or subject_id = auth.uid() or public.has_admin_permission('moderation.manage'));
drop policy if exists fb_insert on public.feedback;
create policy fb_insert on public.feedback for insert to authenticated with check (author_id = auth.uid());
drop policy if exists fb_update on public.feedback;
create policy fb_update on public.feedback for update to authenticated using (subject_id = auth.uid() or public.has_admin_permission('moderation.manage'));
grant select on public.feedback_requests, public.feedback to authenticated;
grant insert (id, kind, author_id, subject_id, message) on public.feedback_requests to authenticated;
grant update (status) on public.feedback_requests to authenticated;
grant insert (id, request_id, kind, author_id, subject_id, body, rating) on public.feedback to authenticated;
grant update (hidden_by_subject, moderation) on public.feedback to authenticated;
revoke execute on function public.feedback_requests_guard(), public.feedback_guard(), public.notify_feedback() from public, anon, authenticated;
revoke execute on function public.profile_feedback(uuid) from public;
grant execute on function public.profile_feedback(uuid) to anon, authenticated;

drop function if exists public.my_notifications(int);
create or replace function public.my_notifications(max_rows int default 50)
returns table (id uuid, kind text, created_at timestamptz, read_at timestamptz, actor_id uuid, actor_username text, actor_display_name text, actor_avatar_key text, i_follow_back boolean, work_id uuid, work_title text, detail text, opportunity_id uuid, opportunity_title text)
language sql stable security definer set search_path = public as $$
  select n.id, n.kind, n.created_at, n.read_at, p.id, p.username, p.display_name, p.avatar_key,
         exists (select 1 from user_follows f where f.follower_id = auth.uid() and f.followee_id = n.actor_id),
         n.work_id, w.title, n.detail, n.opportunity_id, o.title
  from notifications n join profiles p on p.id = n.actor_id left join works w on w.id = n.work_id left join opportunities o on o.id = n.opportunity_id
  where n.user_id = auth.uid() and (n.kind in ('verification', 'suggestion', 'company_verification') or not public.is_blocked_between(auth.uid(), n.actor_id))
    and (n.work_id is null or w.id is not null)
  order by n.created_at desc limit least(greatest(max_rows, 1), 100);
$$;
revoke execute on function public.my_notifications(int) from public, anon;
grant execute on function public.my_notifications(int) to authenticated;

-- ===== prefs-templates

-- WAHAJ — 0020: notification preferences (social events), profile templates.
alter table public.profile_settings add column if not exists notify_follows boolean not null default true;
alter table public.profile_settings add column if not exists notify_likes boolean not null default true;
alter table public.profile_settings add column if not exists notify_comments boolean not null default true;
grant update (notify_follows, notify_likes, notify_comments) on public.profile_settings to authenticated;
create or replace function public.notifications_prefs()
returns trigger language plpgsql security definer set search_path = public as $$
declare ps profile_settings;
begin
  select * into ps from profile_settings where user_id = new.user_id;
  if ps.user_id is not null and ((new.kind = 'follow' and not ps.notify_follows) or (new.kind = 'like' and not ps.notify_likes) or (new.kind = 'comment' and not ps.notify_comments)) then
    return null; -- recipient opted out of this social event; system/decision notifications are always delivered
  end if;
  return new;
end $$;
drop trigger if exists notifications_prefs on public.notifications;
create trigger notifications_prefs before insert on public.notifications for each row execute function public.notifications_prefs();
revoke execute on function public.notifications_prefs() from public, anon, authenticated;

alter table public.profiles add column if not exists profile_template text not null default 'classic' check (profile_template in ('classic', 'minimal', 'creative', 'professional'));
grant update (profile_template) on public.profiles to authenticated;
