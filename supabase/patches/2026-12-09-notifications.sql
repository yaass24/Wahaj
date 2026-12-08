-- WAHAJ patch: notifications (0012). SAFE TO RE-RUN. Supabase → SQL Editor → Run.

-- WAHAJ — 0012: in-app notifications (new follower). Written only by triggers; users read/mark their own.
create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  actor_id uuid not null references public.profiles (id) on delete cascade,
  kind text not null check (kind in ('follow')),
  read_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists notifications_user_idx on public.notifications (user_id, created_at desc);
create unique index if not exists notifications_follow_once on public.notifications (user_id, actor_id, kind);

create or replace function public.notify_follow()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    if new.follower_id <> new.followee_id and not public.is_blocked_between(new.follower_id, new.followee_id) then
      insert into notifications (user_id, actor_id, kind) values (new.followee_id, new.follower_id, 'follow')
      on conflict (user_id, actor_id, kind) do update set created_at = now(), read_at = null;
    end if;
    return new;
  else
    delete from notifications where user_id = old.followee_id and actor_id = old.follower_id and kind = 'follow';
    return old;
  end if;
end $$;
drop trigger if exists user_follows_notify on public.user_follows;
create trigger user_follows_notify after insert or delete on public.user_follows for each row execute function public.notify_follow();

create or replace function public.my_notifications(max_rows int default 50)
returns table (id uuid, kind text, created_at timestamptz, read_at timestamptz, actor_id uuid, actor_username text, actor_display_name text, actor_avatar_key text, i_follow_back boolean)
language sql stable security definer set search_path = public as $$
  select n.id, n.kind, n.created_at, n.read_at, p.id, p.username, p.display_name, p.avatar_key,
         exists (select 1 from user_follows f where f.follower_id = auth.uid() and f.followee_id = n.actor_id)
  from notifications n join profiles p on p.id = n.actor_id
  where n.user_id = auth.uid() and not public.is_blocked_between(auth.uid(), n.actor_id)
  order by n.created_at desc limit least(greatest(max_rows, 1), 100);
$$;
create or replace function public.unread_notification_count()
returns int language sql stable security definer set search_path = public as $$
  select count(*)::int from notifications n where n.user_id = auth.uid() and n.read_at is null and not public.is_blocked_between(auth.uid(), n.actor_id);
$$;
create or replace function public.mark_notifications_read()
returns void language sql security invoker set search_path = public as $$
  update notifications set read_at = now() where user_id = auth.uid() and read_at is null;
$$;

alter table public.notifications enable row level security;
drop policy if exists notifications_select_own on public.notifications;
create policy notifications_select_own on public.notifications for select to authenticated using (user_id = auth.uid());
drop policy if exists notifications_update_own on public.notifications;
create policy notifications_update_own on public.notifications for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
grant select on public.notifications to authenticated;
grant update (read_at) on public.notifications to authenticated;
revoke execute on function public.notify_follow() from public, anon, authenticated;
revoke execute on function public.my_notifications(int), public.unread_notification_count(), public.mark_notifications_read() from public, anon;
grant execute on function public.my_notifications(int), public.unread_notification_count(), public.mark_notifications_read() to authenticated;
do $$ begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'notifications') then
    alter publication supabase_realtime add table public.notifications;
  end if;
end $$;
