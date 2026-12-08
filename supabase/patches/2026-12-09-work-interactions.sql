-- WAHAJ patch: likes, comments, bookmarks, boards (0013). SAFE TO RE-RUN. Supabase → SQL Editor → Run.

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
