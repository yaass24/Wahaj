-- WAHAJ patch: recommendations & reviews (0019). SAFE TO RE-RUN. Run AFTER 2026-12-09-media-talent.sql.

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
