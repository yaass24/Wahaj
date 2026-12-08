-- WAHAJ — 0009: profile photos, follow stats, and private 1:1 text messaging (BR-21, BR-22).
-- All access enforced in the database: participants only, messaging preferences, blocking, quotas.

-- ---------------------------------------------------------------------------
-- Profile photos (public, processed 512px images; originals never stored)
-- ---------------------------------------------------------------------------
alter table public.profiles add constraint profiles_avatar_owner
  check (avatar_key is null or avatar_key ~ ('^' || id::text || '/avatar-[0-9]{10,16}\.(webp|jpg)$'));

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', true, 1048576, array['image/jpeg', 'image/webp'])
on conflict (id) do update set public = true, file_size_limit = 1048576, allowed_mime_types = array['image/jpeg', 'image/webp'];

create policy avatars_upload on storage.objects for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text and public.is_active_user());
create policy avatars_delete on storage.objects for delete to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
-- No SELECT policy: public bucket files are served by URL; the API cannot list all users' avatars.

-- ---------------------------------------------------------------------------
-- Messaging
-- ---------------------------------------------------------------------------
create table public.conversations (
  id uuid primary key default gen_random_uuid(),
  pair_key text not null unique,            -- least(uuid)||':'||greatest(uuid): one conversation per pair
  created_at timestamptz not null default now(),
  last_message_at timestamptz not null default now()
);

create table public.conversation_members (
  conversation_id uuid not null references public.conversations (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  last_read_at timestamptz not null default now(),
  primary key (conversation_id, user_id)
);
create index conversation_members_user_idx on public.conversation_members (user_id);

create table public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations (id) on delete cascade,
  sender_id uuid not null references public.profiles (id) on delete cascade,
  body text not null check (char_length(btrim(body)) between 1 and 2000),
  client_id uuid not null,                  -- idempotency key: retries never duplicate a message
  created_at timestamptz not null default now(),
  unique (sender_id, client_id)
);
create index messages_conv_idx on public.messages (conversation_id, created_at);

create or replace function public.is_conversation_member(conv uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from conversation_members where conversation_id = conv and user_id = auth.uid());
$$;

-- Server-side messaging preference check (recipient's setting, blocking, account state).
create or replace function public.can_message(sender uuid, recipient uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select sender is not null and recipient is not null and sender <> recipient
    and exists (select 1 from profiles where id = sender and status = 'active' and age_confirmed_at is not null)
    and exists (select 1 from profiles where id = recipient and status in ('active', 'restricted'))
    and not public.is_blocked_between(sender, recipient)
    and coalesce((select case s.message_permission
                    when 'everyone' then true
                    when 'following' then exists (select 1 from user_follows f where f.follower_id = recipient and f.followee_id = sender)
                    when 'verified_companies' then false   -- company verification not launched yet
                    else false end
                  from profile_settings s where s.user_id = recipient), false);
$$;

-- May the current user send into this conversation? Either the other participant allows it,
-- or the other participant has already written to them (replies are always allowed unless blocked).
create or replace function public.can_send(conv uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select public.is_conversation_member(conv) and public.is_active_user() and exists (
    select 1 from conversation_members o
    where o.conversation_id = conv and o.user_id <> auth.uid()
      and not public.is_blocked_between(auth.uid(), o.user_id)
      and (public.can_message(auth.uid(), o.user_id)
           or exists (select 1 from messages m where m.conversation_id = conv and m.sender_id = o.user_id)));
$$;

create or replace function public.start_conversation(other uuid)
returns uuid language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); k text; cid uuid;
begin
  if me is null then raise exception 'not authenticated' using errcode = '42501'; end if;
  if other = me then raise exception 'cannot message yourself' using errcode = '22023'; end if;
  k := least(me::text, other::text) || ':' || greatest(me::text, other::text);
  select id into cid from conversations where pair_key = k;
  if cid is not null then
    if public.is_blocked_between(me, other) then raise exception 'messaging not allowed' using errcode = '42501'; end if;
    return cid;                                -- reuse existing conversation, never duplicate
  end if;
  if not public.is_active_user() or not public.can_message(me, other) then
    raise exception 'messaging not allowed' using errcode = '42501';
  end if;
  insert into conversations (pair_key) values (k) returning id into cid;
  insert into conversation_members (conversation_id, user_id) values (cid, me), (cid, other);
  return cid;
end $$;

create or replace function public.my_conversations()
returns table (conversation_id uuid, other_id uuid, other_username text, other_display_name text, other_avatar_key text,
               last_body text, last_at timestamptz, last_from_me boolean, unread bigint, blocked boolean)
language sql stable security definer set search_path = public as $$
  select c.id, p.id, p.username::text, p.display_name, p.avatar_key,
         lm.body, coalesce(lm.created_at, c.created_at), lm.sender_id = auth.uid(),
         (select count(*) from messages m where m.conversation_id = c.id and m.sender_id <> auth.uid() and m.created_at > me.last_read_at),
         public.is_blocked_between(auth.uid(), p.id)
  from conversation_members me
  join conversations c on c.id = me.conversation_id
  join conversation_members o on o.conversation_id = c.id and o.user_id <> me.user_id
  join profiles p on p.id = o.user_id
  left join lateral (select body, created_at, sender_id from messages m where m.conversation_id = c.id order by created_at desc limit 1) lm on true
  where me.user_id = auth.uid()
  order by coalesce(lm.created_at, c.created_at) desc;
$$;

create or replace function public.unread_message_count()
returns bigint language sql stable security definer set search_path = public as $$
  select count(*) from conversation_members me join messages m on m.conversation_id = me.conversation_id
  where me.user_id = auth.uid() and m.sender_id <> auth.uid() and m.created_at > me.last_read_at
    and not exists (select 1 from conversation_members o where o.conversation_id = me.conversation_id and o.user_id <> me.user_id and public.is_blocked_between(auth.uid(), o.user_id));
$$;

-- Anti-spam quotas + conversation bookkeeping
create or replace function public.messages_before_insert()
returns trigger language plpgsql security definer set search_path = public as $$
declare n int;
begin
  select count(*) into n from messages where sender_id = new.sender_id and created_at > now() - interval '1 minute';
  if n >= 30 then raise exception 'message rate limit reached' using errcode = '54000'; end if;
  select count(*) into n from messages where sender_id = new.sender_id and created_at > now() - interval '24 hours';
  if n >= 1000 then raise exception 'daily message limit reached' using errcode = '54000'; end if;
  new.created_at := now();
  return new;
end $$;
create trigger messages_before_insert before insert on public.messages for each row execute function public.messages_before_insert();

create or replace function public.messages_after_insert()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  update conversations set last_message_at = new.created_at where id = new.conversation_id;
  update conversation_members set last_read_at = new.created_at where conversation_id = new.conversation_id and user_id = new.sender_id;
  return null;
end $$;
create trigger messages_after_insert after insert on public.messages for each row execute function public.messages_after_insert();

create or replace function public.mark_conversation_read(conv uuid)
returns void language sql security definer set search_path = public as $$
  update conversation_members set last_read_at = now() where conversation_id = conv and user_id = auth.uid();
$$;

-- ---------------------------------------------------------------------------
-- Profile stats (respects visibility/blocking via can_view_profile)
-- ---------------------------------------------------------------------------
create or replace function public.profile_stats(target uuid)
returns table (followers bigint, following bigint, works bigint, is_following boolean, follows_me boolean, can_message boolean)
language sql stable security definer set search_path = public as $$
  select
    (select count(*) from user_follows f where f.followee_id = target and public.can_view_profile(f.follower_id)),
    (select count(*) from user_follows f where f.follower_id = target and public.can_view_profile(f.followee_id)),
    (select count(*) from works w where w.owner_id = target and public.can_view_work(w)),
    exists (select 1 from user_follows f where f.follower_id = auth.uid() and f.followee_id = target),
    exists (select 1 from user_follows f where f.follower_id = target and f.followee_id = auth.uid()),
    public.can_message(auth.uid(), target)
  where public.can_view_profile(target);
$$;

-- Grants (explicit; defaults are closed since 0006)
grant select on public.conversations, public.conversation_members, public.messages to authenticated;
grant insert (conversation_id, sender_id, body, client_id) on public.messages to authenticated;
revoke execute on function public.messages_before_insert(), public.messages_after_insert() from public, anon, authenticated;
grant execute on function public.profile_stats(uuid), public.can_message(uuid, uuid) to anon, authenticated;
grant execute on function public.is_conversation_member(uuid), public.can_send(uuid), public.start_conversation(uuid),
  public.my_conversations(), public.unread_message_count(), public.mark_conversation_read(uuid) to authenticated;

alter table public.conversations enable row level security;
alter table public.conversation_members enable row level security;
alter table public.messages enable row level security;

create policy conversations_member on public.conversations for select to authenticated using (public.is_conversation_member(id));
create policy members_member on public.conversation_members for select to authenticated using (public.is_conversation_member(conversation_id));
create policy messages_member_read on public.messages for select to authenticated using (public.is_conversation_member(conversation_id));
create policy messages_send on public.messages for insert to authenticated
  with check (sender_id = auth.uid() and public.can_send(conversation_id));

-- Realtime: deliver new messages to participants (Supabase applies RLS to postgres_changes).
do $$ begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table public.messages;
  end if;
end $$;

-- ---------------------------------------------------------------------------
-- Search (parameterised RPCs: no client-built filter strings). Arabic-aware normalisation
-- is applied for matching only; stored/displayed text is never changed.
-- ---------------------------------------------------------------------------
create or replace function public.normalize_search(t text)
returns text language sql immutable as $$
  select regexp_replace(translate(lower(coalesce(t, '')), 'أإآٱةىـ', 'ااااهي'), '[ً-ْ]', '', 'g');
$$;

-- SECURITY INVOKER: results are filtered by the caller's own RLS (blocking, suspension, visibility).
create or replace function public.search_people(q text, max_rows int default 30)
returns table (id uuid, username text, display_name text, headline text, avatar_key text)
language sql stable security invoker set search_path = public as $$
  select p.id, p.username::text, p.display_name, p.headline, p.avatar_key
  from profiles p
  where char_length(ltrim(btrim(q), '@')) between 1 and 60
    and (public.normalize_search(p.display_name) like '%' || public.normalize_search(ltrim(btrim(q), '@')) || '%'
         or p.username::text like '%' || lower(ltrim(btrim(q), '@')) || '%')
  order by (p.username::text = lower(ltrim(btrim(q), '@'))) desc, (public.normalize_search(p.display_name) like public.normalize_search(ltrim(btrim(q), '@')) || '%') desc, p.display_name
  limit least(greatest(max_rows, 1), 50);
$$;

create or replace function public.search_works(q text, max_rows int default 30)
returns table (id uuid, title text, image_path text, visibility public.visibility, owner_id uuid, created_at timestamptz)
language sql stable security invoker set search_path = public as $$
  select w.id, w.title, w.image_path, w.visibility, w.owner_id, w.created_at
  from works w
  where char_length(btrim(q)) between 1 and 60 and w.visibility = 'public'
    and (public.normalize_search(w.title) like '%' || public.normalize_search(btrim(q)) || '%'
         or public.normalize_search(coalesce(w.description, '')) like '%' || public.normalize_search(btrim(q)) || '%')
  order by w.created_at desc
  limit least(greatest(max_rows, 1), 50);
$$;
grant execute on function public.normalize_search(text), public.search_people(text, int), public.search_works(text, int) to anon, authenticated;
