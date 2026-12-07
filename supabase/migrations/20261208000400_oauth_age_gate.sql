-- WAHAJ — 0004: support Google (OAuth) sign-in.
-- OAuth providers send no 18+ confirmation, so the profile is created unconfirmed and the
-- account cannot act (is_active_user() = false) until the user confirms age in onboarding.
alter table public.profiles alter column age_confirmed_at drop not null;

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  acct public.account_type;
  uname text;
begin
  acct := case meta->>'account_type' when 'company' then 'company'::public.account_type else 'individual'::public.account_type end;
  uname := lower(regexp_replace(coalesce(nullif(meta->>'username', ''), 'user_' || substr(replace(new.id::text, '-', ''), 1, 12)), '[^a-z0-9_]', '', 'gi'));
  if char_length(uname) < 3 then uname := 'user_' || substr(replace(new.id::text, '-', ''), 1, 12); end if;
  insert into profiles (id, account_type, username, display_name, preferred_locale, age_confirmed_at)
  values (new.id, acct, uname,
          left(coalesce(nullif(meta->>'display_name', ''), nullif(meta->>'full_name', ''), nullif(meta->>'name', ''), uname), 80),
          case when meta->>'locale' = 'en' then 'en' else 'ar' end,
          case when coalesce((meta->>'age_confirmed')::boolean, false) then now() end);
  insert into profile_settings (user_id) values (new.id);
  return new;
end $$;

create or replace function public.is_active_user()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and status = 'active' and age_confirmed_at is not null);
$$;

-- Called once from onboarding (web + mobile). Account type can be chosen only at this step.
create or replace function public.confirm_age_and_account_type(is_adult boolean, acct public.account_type default 'individual')
returns void language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not authenticated' using errcode = '42501'; end if;
  if is_adult is not true then raise exception 'WAHAJ is for adults 18+' using errcode = '22023'; end if;
  update profiles set age_confirmed_at = now(), account_type = acct
   where id = auth.uid() and age_confirmed_at is null;
end $$;
revoke execute on function public.confirm_age_and_account_type(boolean, public.account_type) from public, anon;
grant execute on function public.confirm_age_and_account_type(boolean, public.account_type) to authenticated;
