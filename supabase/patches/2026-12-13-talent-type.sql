-- WAHAJ patch: talent type (0024). SAFE TO RE-RUN.

-- 0024 Talent type: each person picks one main talent category from a dropdown, so others can find them by it.
alter table public.profiles add column if not exists talent_category_id uuid references public.categories (id) on delete set null;
create index if not exists profiles_talent_category_idx on public.profiles (talent_category_id) where talent_category_id is not null;

-- public presentation column: readable by everyone, editable by the owner (row RLS already limits updates to self)
grant select (talent_category_id) on public.profiles to anon, authenticated;
grant update (talent_category_id) on public.profiles to authenticated;

-- only active categories can be chosen
create or replace function public.talent_category_guard() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.talent_category_id is not null and new.talent_category_id is distinct from coalesce(old.talent_category_id, '00000000-0000-0000-0000-000000000000'::uuid)
     and not exists (select 1 from public.categories c where c.id = new.talent_category_id and c.is_active) then
    raise exception 'invalid talent category' using errcode = '22023';
  end if;
  return new;
end $$;
revoke all on function public.talent_category_guard() from public, anon, authenticated;
drop trigger if exists profiles_talent_category_guard on public.profiles;
create trigger profiles_talent_category_guard before insert or update of talent_category_id on public.profiles
  for each row execute function public.talent_category_guard();

-- search people by name/username and/or talent type (category alone lists people of that type)
drop function if exists public.search_people(text, int);
create or replace function public.search_people(q text, max_rows int default 30, category uuid default null)
returns table (id uuid, username text, display_name text, headline text, avatar_key text, talent_category_id uuid)
language sql stable security invoker set search_path = public as $$
  select p.id, p.username::text, p.display_name, p.headline, p.avatar_key, p.talent_category_id
  from profiles p
  where (category is null or p.talent_category_id = category)
    and (
      (category is not null and char_length(btrim(coalesce(q, ''))) = 0)
      or (char_length(ltrim(btrim(coalesce(q, '')), '@')) between 1 and 60
          and (public.normalize_search(p.display_name) like '%' || public.normalize_search(ltrim(btrim(q), '@')) || '%'
               or p.username::text like '%' || lower(ltrim(btrim(q), '@')) || '%'))
    )
  order by (p.username::text = lower(ltrim(btrim(coalesce(q, '')), '@'))) desc,
           (public.normalize_search(p.display_name) like public.normalize_search(ltrim(btrim(coalesce(q, '')), '@')) || '%') desc,
           p.created_at desc
  limit least(greatest(max_rows, 1), 50);
$$;
revoke all on function public.search_people(text, int, uuid) from public;
grant execute on function public.search_people(text, int, uuid) to anon, authenticated;
