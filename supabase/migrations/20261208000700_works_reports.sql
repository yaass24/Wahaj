-- WAHAJ — 0007: original works (image + text), reports, and private image storage.
-- Security gates applied: ownership, visibility, blocking, moderation state, quotas, explicit grants
-- (default privileges are closed since 0006), reporting before UGC launch.

create table public.works (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles (id) on delete cascade,
  title text not null check (char_length(btrim(title)) between 1 and 120),
  description text check (char_length(description) <= 2000),
  category_id uuid references public.categories (id) on delete set null,
  visibility public.visibility not null default 'public',
  moderation public.moderation_state not null default 'active',
  image_path text check (image_path is null or image_path ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}\.(jpg|webp)$'),
  created_on date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (image_path is null or split_part(image_path, '/', 1) = owner_id::text)
);
create index works_feed_idx on public.works (created_at desc) where visibility = 'public' and moderation = 'active';
create index works_owner_idx on public.works (owner_id, created_at desc);
create index works_category_idx on public.works (category_id);
create trigger works_updated_at before update on public.works for each row execute function public.set_updated_at();

create table public.work_skills (
  work_id uuid not null references public.works (id) on delete cascade,
  skill_id uuid not null references public.skills (id) on delete restrict,
  primary key (work_id, skill_id)
);

create table public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles (id) on delete cascade,
  work_id uuid references public.works (id) on delete cascade,
  profile_id uuid references public.profiles (id) on delete cascade,
  reason public.report_reason not null,
  details text check (char_length(details) <= 1000),
  status public.report_status not null default 'open',
  handled_by uuid references public.profiles (id) on delete set null,
  handled_at timestamptz,
  resolution text check (char_length(resolution) <= 1000),
  created_at timestamptz not null default now(),
  check ((work_id is not null)::int + (profile_id is not null)::int = 1),
  check (profile_id is null or profile_id <> reporter_id)
);
create index reports_queue_idx on public.reports (status, created_at);
create unique index reports_once_per_target on public.reports (reporter_id, coalesce(work_id, profile_id)) where status in ('open', 'in_review');

-- Visibility helper used by RLS on works and storage.
create or replace function public.can_view_work(w public.works)
returns boolean language sql stable security definer set search_path = public as $$
  select w.owner_id = auth.uid()
      or public.has_admin_permission('moderation.manage')
      or (w.visibility = 'public' and w.moderation = 'active' and public.can_view_profile(w.owner_id));
$$;
grant execute on function public.can_view_work(public.works) to anon, authenticated;

-- Quotas (abuse / spam control enforced in the database, independent of the UI).
create or replace function public.enforce_quota()
returns trigger language plpgsql security definer set search_path = public as $$
declare n int;
begin
  if tg_table_name = 'works' then
    select count(*) into n from works where owner_id = new.owner_id and created_at > now() - interval '24 hours';
    if n >= 30 then raise exception 'daily publishing limit reached' using errcode = '54000'; end if;
  elsif tg_table_name = 'reports' then
    select count(*) into n from reports where reporter_id = new.reporter_id and created_at > now() - interval '24 hours';
    if n >= 20 then raise exception 'daily report limit reached' using errcode = '54000'; end if;
  end if;
  return new;
end $$;
create trigger works_quota before insert on public.works for each row execute function public.enforce_quota();
create trigger reports_quota before insert on public.reports for each row execute function public.enforce_quota();

-- Clients cannot change moderation state or force a report status.
create or replace function public.works_protect()
returns trigger language plpgsql as $$
begin
  if current_user in ('anon', 'authenticated') and not public.has_admin_permission('moderation.manage') then
    if tg_op = 'INSERT' then new.moderation := 'active';
    elsif new.moderation is distinct from old.moderation or new.owner_id is distinct from old.owner_id then
      raise exception 'not allowed' using errcode = '42501';
    end if;
  end if;
  return new;
end $$;
create trigger works_protect before insert or update on public.works for each row execute function public.works_protect();

-- Grants (explicit; nothing is open by default)
grant select on public.works, public.work_skills to anon, authenticated;
grant insert (id, owner_id, title, description, category_id, visibility, image_path, created_on) on public.works to authenticated;
grant update (title, description, category_id, visibility, image_path, created_on) on public.works to authenticated;
grant update (moderation) on public.works to authenticated; -- RLS + trigger restrict to moderators
grant delete on public.works to authenticated;
grant insert, delete on public.work_skills to authenticated;
grant insert (reporter_id, work_id, profile_id, reason, details) on public.reports to authenticated;
grant select on public.reports to authenticated;
grant update (status, handled_by, handled_at, resolution) on public.reports to authenticated;
revoke execute on function public.enforce_quota() from public, anon, authenticated;
revoke execute on function public.works_protect() from public, anon, authenticated;

alter table public.works enable row level security;
alter table public.work_skills enable row level security;
alter table public.reports enable row level security;

create policy works_select on public.works for select using (public.can_view_work(works));
create policy works_insert on public.works for insert to authenticated
  with check (owner_id = auth.uid() and public.is_active_user()
              and exists (select 1 from public.profiles p where p.id = auth.uid() and p.account_type = 'individual'));
create policy works_update_own on public.works for update to authenticated
  using (owner_id = auth.uid() or public.has_admin_permission('moderation.manage'))
  with check (owner_id = auth.uid() or public.has_admin_permission('moderation.manage'));
create policy works_delete_own on public.works for delete to authenticated
  using (owner_id = auth.uid() or public.has_admin_permission('moderation.manage'));

create policy work_skills_select on public.work_skills for select
  using (exists (select 1 from public.works w where w.id = work_id));  -- inherits works RLS
create policy work_skills_write on public.work_skills for insert to authenticated
  with check (exists (select 1 from public.works w where w.id = work_id and w.owner_id = auth.uid()));
create policy work_skills_delete on public.work_skills for delete to authenticated
  using (exists (select 1 from public.works w where w.id = work_id and w.owner_id = auth.uid()));

create policy reports_insert on public.reports for insert to authenticated
  with check (reporter_id = auth.uid() and public.is_active_user() and status = 'open');
create policy reports_select on public.reports for select to authenticated
  using (reporter_id = auth.uid() or public.has_admin_permission('moderation.manage'));
create policy reports_moderate on public.reports for update to authenticated
  using (public.has_admin_permission('moderation.manage')) with check (public.has_admin_permission('moderation.manage'));

-- ---------------------------------------------------------------------------
-- Private image storage (Supabase Storage). Bucket is NOT public: images are served
-- through short-lived signed URLs only to viewers allowed by can_view_work().
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('works', 'works', false, 5242880, array['image/jpeg', 'image/webp'])
on conflict (id) do update set public = false, file_size_limit = 5242880, allowed_mime_types = array['image/jpeg', 'image/webp'];

create policy works_images_upload on storage.objects for insert to authenticated
  with check (bucket_id = 'works' and (storage.foldername(name))[1] = auth.uid()::text and public.is_active_user());
create policy works_images_read on storage.objects for select to anon, authenticated
  using (bucket_id = 'works' and (
    (storage.foldername(name))[1] = auth.uid()::text
    or exists (select 1 from public.works w where w.image_path = storage.objects.name and public.can_view_work(w))));
create policy works_images_delete on storage.objects for delete to authenticated
  using (bucket_id = 'works' and (storage.foldername(name))[1] = auth.uid()::text);
