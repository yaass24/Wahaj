-- WAHAJ patch: companies, opportunities, applications (0015). SAFE TO RE-RUN. Run AFTER 2026-12-09-verification.sql.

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
