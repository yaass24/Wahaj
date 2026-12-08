-- WAHAJ patch for an EXISTING project (already set up with setup.sql before 2026-12-08 security hardening).
-- Paste into Supabase → SQL Editor → Run once.

-- WAHAJ — 0005: security hardening after audit (2026-12-08)
-- 1) Block relationships are private: nobody may probe is_blocked_between() directly.
--    RLS helpers call it internally as definer, so revoking client access is safe.
revoke execute on function public.is_blocked_between(uuid, uuid) from public, anon, authenticated;

-- 2) Trigger functions are not meant to be called by clients.
revoke execute on function public.handle_new_user() from public, anon, authenticated;
revoke execute on function public.blocks_cleanup() from public, anon, authenticated;
revoke execute on function public.follows_guard() from public, anon, authenticated;

-- 3) Profiles: expose only public presentation columns. Moderation status, age-confirmation
--    time, onboarding state and locale are private account data.
revoke select on public.profiles from anon, authenticated;
grant select (id, username, display_name, bio, avatar_key, headline, open_to_opportunities,
              account_type, search_vector, created_at)
  on public.profiles to anon, authenticated;

-- Owner-only access to private account fields.
create or replace function public.get_my_account()
returns table (status public.account_status, age_confirmed_at timestamptz,
               onboarding_completed_at timestamptz, preferred_locale text)
language sql stable security definer set search_path = public as $$
  select p.status, p.age_confirmed_at, p.onboarding_completed_at, p.preferred_locale
  from profiles p where p.id = auth.uid();
$$;
revoke execute on function public.get_my_account() from public, anon;
grant execute on function public.get_my_account() to authenticated;
