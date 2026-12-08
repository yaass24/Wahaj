-- WAHAJ patch: skill verification + suggestions review (0014). SAFE TO RE-RUN. Run AFTER 2026-12-09-work-interactions.sql.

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
