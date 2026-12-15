-- WAHAJ — 0026: talents design their own profile page (owner 2026-12-15: «ابي الشخص يصمم بروفايله بنفسه ويكون فيه تمبلتس»).
-- Additive only: one new nullable column, one validation function, column grants. No data is changed or removed.
--
-- profiles.profile_design holds a small, strictly validated JSON document chosen in the profile designer:
--   { "v":1, "template":"gallery", "accent":"sand", "header":"band", "layout":"masonry",
--     "stats":true, "featured":"<work uuid>"|null, "sections":["works","about","skills",...] }
-- Only enumerated values are accepted, so no free text, URLs, CSS or HTML can be stored here.
-- The page renders only what RLS already lets the viewer read (e.g. a featured work that is private stays hidden).

create or replace function public.profile_design_valid(d jsonb)
returns boolean language plpgsql immutable set search_path = public as $$
declare k text; s jsonb; seen text[] := '{}';
begin
  if d is null then return true; end if;
  if jsonb_typeof(d) <> 'object' or octet_length(d::text) > 1024 then return false; end if;
  for k in select jsonb_object_keys(d) loop
    if k not in ('v', 'template', 'accent', 'header', 'layout', 'stats', 'featured', 'sections') then return false; end if;
  end loop;
  if coalesce(d->>'v', '') <> '1' then return false; end if;
  if coalesce(d->>'template', '') not in ('classic', 'gallery', 'resume', 'story', 'studio', 'quiet') then return false; end if;
  if coalesce(d->>'accent', '') not in ('burgundy', 'navy', 'sand') then return false; end if;
  if coalesce(d->>'header', '') not in ('standard', 'centered', 'split', 'band') then return false; end if;
  if coalesce(d->>'layout', '') not in ('masonry', 'grid', 'list', 'showcase') then return false; end if;
  if jsonb_typeof(d->'stats') is distinct from 'boolean' then return false; end if;
  if d ? 'featured' and jsonb_typeof(d->'featured') <> 'null' then
    if jsonb_typeof(d->'featured') <> 'string' or (d->>'featured') !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then return false; end if;
  end if;
  if jsonb_typeof(d->'sections') is distinct from 'array' or jsonb_array_length(d->'sections') > 7 then return false; end if;
  for s in select value from jsonb_array_elements(d->'sections') loop
    if jsonb_typeof(s) <> 'string' or (s #>> '{}') not in ('about', 'skills', 'journey', 'works', 'details', 'achievements', 'feedback')
       or (s #>> '{}') = any(seen) then return false; end if;
    seen := seen || (s #>> '{}');
  end loop;
  -- Works are the core of a WAHAJ profile (Skills → Original Work → Evidence): they cannot be hidden.
  if not ('works' = any(seen)) then return false; end if;
  return true;
end $$;
-- Used by the CHECK constraint below, which Postgres evaluates with the rights of whoever updates the row, so every
-- role that can update profiles needs EXECUTE. It is a pure validator: it reads no table and returns only true/false.
grant execute on function public.profile_design_valid(jsonb) to anon, authenticated, service_role;

alter table public.profiles add column if not exists profile_design jsonb;
do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'profiles_profile_design_valid') then
    alter table public.profiles add constraint profiles_profile_design_valid check (public.profile_design_valid(profile_design));
  end if;
end $$;

-- The owner edits their own design (row access stays with the existing profiles_update_own RLS policy).
grant update (profile_design) on public.profiles to authenticated;

-- Presentation columns are public like the rest of the profile (BR-03). cover_key and profile_template were
-- added in 0019/0020 without a SELECT grant, so covers and templates could never load for anyone; fixed here.
grant select (profile_design, profile_template, cover_key) on public.profiles to anon, authenticated;
