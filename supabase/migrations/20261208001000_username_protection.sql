-- WAHAJ — 0010: username squatting protection.
-- 1) A requested username is only applied after the email address is confirmed (bots with fake
--    emails never reserve names). OAuth sign-ups arrive confirmed and get the name immediately.
-- 2) Reserved names cannot be taken. 3) Username changes are limited to once per 7 days.

alter table public.profiles
  add column requested_username citext,
  add column username_changed_at timestamptz;

create or replace function public.is_reserved_username(u text)
returns boolean language sql immutable as $$
  select lower(u) = any (array['admin','administrator','root','system','wahaj','wahaj_official','official','support','help',
    'moderator','mod','staff','team','security','privacy','legal','abuse','report','api','www','mail','info','contact',
    'null','undefined','anonymous','settings','login','signup','app','about','terms'])
    or lower(u) like 'wahaj%' or lower(u) like 'admin%';
$$;

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  acct public.account_type;
  wanted text; temp text; tv text := nullif(left(meta->>'terms_version', 20), '');
begin
  acct := case meta->>'account_type' when 'company' then 'company'::public.account_type else 'individual'::public.account_type end;
  temp := 'user_' || substr(replace(new.id::text, '-', ''), 1, 12);
  wanted := lower(regexp_replace(coalesce(nullif(meta->>'username', ''), ''), '[^a-z0-9_]', '', 'gi'));
  if char_length(wanted) < 3 or char_length(wanted) > 30 or public.is_reserved_username(wanted)
     or exists (select 1 from profiles where username = wanted) then wanted := null; end if;
  insert into profiles (id, account_type, username, requested_username, display_name, preferred_locale, age_confirmed_at, terms_version, terms_accepted_at)
  values (new.id, acct,
          case when new.email_confirmed_at is not null and wanted is not null then wanted else temp end,
          case when new.email_confirmed_at is null then wanted end,
          left(coalesce(nullif(meta->>'display_name', ''), nullif(meta->>'full_name', ''), nullif(meta->>'name', ''), coalesce(wanted, temp)), 80),
          case when meta->>'locale' = 'en' then 'en' else 'ar' end,
          case when coalesce((meta->>'age_confirmed')::boolean, false) then now() end,
          tv, case when tv is not null then now() end);
  insert into profile_settings (user_id) values (new.id);
  return new;
end $$;

-- When the email gets confirmed, apply the requested username if it is still free.
create or replace function public.handle_email_confirmed()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if old.email_confirmed_at is null and new.email_confirmed_at is not null then
    update profiles p set username = p.requested_username, requested_username = null
     where p.id = new.id and p.requested_username is not null
       and not exists (select 1 from profiles o where o.username = p.requested_username and o.id <> p.id);
    update profiles set requested_username = null where id = new.id;
  end if;
  return new;
end $$;
create trigger on_auth_user_confirmed after update of email_confirmed_at on auth.users
  for each row execute function public.handle_email_confirmed();

-- Client-side username changes: no reserved names; at most once every 7 days
-- (the first change away from the automatic user_xxx name is always allowed).
create or replace function public.profiles_username_guard()
returns trigger language plpgsql as $$
begin
  if current_user in ('anon', 'authenticated') and new.username is distinct from old.username then
    if public.is_reserved_username(new.username) then
      raise exception 'username not available' using errcode = '23505';
    end if;
    if old.username::text not like 'user\_%' and old.username_changed_at is not null
       and old.username_changed_at > now() - interval '7 days' then
      raise exception 'username can be changed once every 7 days' using errcode = '54000';
    end if;
    new.username_changed_at := now();
  end if;
  return new;
end $$;
create trigger profiles_username_guard before update of username on public.profiles
  for each row execute function public.profiles_username_guard();

revoke execute on function public.handle_email_confirmed(), public.profiles_username_guard() from public, anon, authenticated;
grant execute on function public.is_reserved_username(text) to anon, authenticated;
