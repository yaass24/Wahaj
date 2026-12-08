-- WAHAJ patch: text/link works, cover image, saved candidates, talent search (0018). SAFE TO RE-RUN. Run AFTER 2026-12-09-drafts.sql.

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
