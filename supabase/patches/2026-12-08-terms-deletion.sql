-- WAHAJ patch: terms acceptance, blocked-users list, account deletion (migration 0008). Run ONCE in Supabase → SQL Editor.

-- WAHAJ — 0008: terms acceptance, blocked-users list, secure self-service account deletion.
-- Store compliance (Google Play / App Store): in-app account deletion; recorded terms acceptance.

alter table public.profiles add column terms_version text, add column terms_accepted_at timestamptz;
-- (private columns: not added to the public column grant from 0005)

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  acct public.account_type;
  uname text;
  tv text := nullif(left(meta->>'terms_version', 20), '');
begin
  acct := case meta->>'account_type' when 'company' then 'company'::public.account_type else 'individual'::public.account_type end;
  uname := lower(regexp_replace(coalesce(nullif(meta->>'username', ''), 'user_' || substr(replace(new.id::text, '-', ''), 1, 12)), '[^a-z0-9_]', '', 'gi'));
  if char_length(uname) < 3 then uname := 'user_' || substr(replace(new.id::text, '-', ''), 1, 12); end if;
  insert into profiles (id, account_type, username, display_name, preferred_locale, age_confirmed_at, terms_version, terms_accepted_at)
  values (new.id, acct, uname,
          left(coalesce(nullif(meta->>'display_name', ''), nullif(meta->>'full_name', ''), nullif(meta->>'name', ''), uname), 80),
          case when meta->>'locale' = 'en' then 'en' else 'ar' end,
          case when coalesce((meta->>'age_confirmed')::boolean, false) then now() end,
          tv, case when tv is not null then now() end);
  insert into profile_settings (user_id) values (new.id);
  return new;
end $$;

-- Active = not suspended + 18+ confirmed + current terms accepted.
create or replace function public.is_active_user()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and status = 'active'
                 and age_confirmed_at is not null and terms_accepted_at is not null);
$$;

drop function public.confirm_age_and_account_type(boolean, public.account_type);
create function public.confirm_age_and_account_type(is_adult boolean, acct public.account_type default 'individual', terms text default null)
returns void language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not authenticated' using errcode = '42501'; end if;
  if is_adult is not true then raise exception 'WAHAJ is for adults 18+' using errcode = '22023'; end if;
  update profiles set age_confirmed_at = now(), account_type = acct where id = auth.uid() and age_confirmed_at is null;
  if terms is not null then
    update profiles set terms_version = left(terms, 20), terms_accepted_at = now() where id = auth.uid();
  end if;
end $$;

create or replace function public.accept_terms(version text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null or coalesce(btrim(version), '') = '' then raise exception 'not allowed' using errcode = '42501'; end if;
  update profiles set terms_version = left(version, 20), terms_accepted_at = now() where id = auth.uid();
end $$;

drop function public.get_my_account();
create function public.get_my_account()
returns table (status public.account_status, age_confirmed_at timestamptz, onboarding_completed_at timestamptz,
               preferred_locale text, terms_version text, terms_accepted_at timestamptz)
language sql stable security definer set search_path = public as $$
  select p.status, p.age_confirmed_at, p.onboarding_completed_at, p.preferred_locale, p.terms_version, p.terms_accepted_at
  from profiles p where p.id = auth.uid();
$$;

-- The blocker may see who they blocked (names only), so they can unblock.
create or replace function public.my_blocked_users()
returns table (id uuid, username text, display_name text, blocked_at timestamptz)
language sql stable security definer set search_path = public as $$
  select p.id, p.username::text, p.display_name, b.created_at
  from blocks b join profiles p on p.id = b.blocked_id
  where b.blocker_id = auth.uid() order by b.created_at desc;
$$;

-- Self-service account deletion. Requires: explicit confirmation word, a recent sign-in
-- (re-authentication within 15 minutes), and that the user's stored files were removed first
-- through the Storage API (so no files are orphaned). Deleting auth.users cascades to every
-- table that references the profile.
create or replace function public.delete_my_account(confirmation text)
returns void language plpgsql security definer set search_path = public, auth as $$
declare uid uuid := auth.uid(); iat bigint;
begin
  if uid is null then raise exception 'not authenticated' using errcode = '42501'; end if;
  if confirmation is distinct from 'DELETE' then raise exception 'confirmation required' using errcode = '22023'; end if;
  iat := nullif(auth.jwt() ->> 'iat', '')::bigint;
  if iat is null or iat < extract(epoch from now())::bigint - 900 then
    raise exception 'reauthentication required' using errcode = '42501';
  end if;
  if exists (select 1 from storage.objects where bucket_id = 'works' and (storage.foldername(name))[1] = uid::text) then
    raise exception 'files must be removed first' using errcode = '55000';
  end if;
  delete from auth.users where id = uid;
end $$;

revoke execute on function public.confirm_age_and_account_type(boolean, public.account_type, text) from public, anon;
revoke execute on function public.accept_terms(text) from public, anon;
revoke execute on function public.get_my_account() from public, anon;
revoke execute on function public.my_blocked_users() from public, anon;
revoke execute on function public.delete_my_account(text) from public, anon;
grant execute on function public.confirm_age_and_account_type(boolean, public.account_type, text), public.accept_terms(text),
  public.get_my_account(), public.my_blocked_users(), public.delete_my_account(text) to authenticated;
grant execute on function public.is_active_user() to anon, authenticated;
