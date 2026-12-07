-- WAHAJ — 0003: authorization helpers, signup hook, grants and Row Level Security
-- Principle: deny by default. Clients (anon/authenticated) never get privileged columns;
-- privileged changes go through security-definer functions that check auth.uid() server-side.

-- ---------------------------------------------------------------------------
-- Helpers (security definer, fixed search_path)
-- ---------------------------------------------------------------------------
create or replace function public.has_admin_permission(perm text)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from admin_members m
    join admin_role_permissions rp on rp.role_id = m.role_id
    join profiles p on p.id = m.user_id and p.status = 'active'
    where m.user_id = auth.uid() and rp.permission_code = perm
  );
$$;

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from admin_members m join profiles p on p.id = m.user_id and p.status = 'active' where m.user_id = auth.uid());
$$;

create or replace function public.is_blocked_between(a uuid, b uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from blocks where (blocker_id = a and blocked_id = b) or (blocker_id = b and blocked_id = a));
$$;

-- Profile is visible unless suspended/pending deletion, or a block exists either way.
create or replace function public.can_view_profile(target uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles p where p.id = target and (
      p.id = auth.uid()
      or public.has_admin_permission('accounts.manage')
      or (p.status in ('active', 'restricted') and not public.is_blocked_between(auth.uid(), target))
  ));
$$;

create or replace function public.is_active_user()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and status = 'active');
$$;

-- ---------------------------------------------------------------------------
-- Signup hook: creates profile + settings. Requires 18+ confirmation (section 17).
-- account_type comes from signup metadata but only 'individual'|'company' are accepted;
-- admin rights can never be self-assigned.
-- ---------------------------------------------------------------------------
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  acct public.account_type;
  uname text;
begin
  if coalesce((meta->>'age_confirmed')::boolean, false) is not true then
    raise exception 'age confirmation (18+) is required' using errcode = '22023';
  end if;
  acct := case meta->>'account_type' when 'company' then 'company'::public.account_type else 'individual'::public.account_type end;
  uname := lower(coalesce(nullif(meta->>'username', ''), 'user_' || substr(replace(new.id::text, '-', ''), 1, 12)));
  insert into profiles (id, account_type, username, display_name, preferred_locale, age_confirmed_at)
  values (new.id, acct, uname, coalesce(nullif(meta->>'display_name', ''), uname),
          case when meta->>'locale' = 'en' then 'en' else 'ar' end, now());
  insert into profile_settings (user_id) values (new.id);
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Blocking removes follow relationships in both directions (section 30).
create or replace function public.blocks_cleanup()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  delete from user_follows where (follower_id = new.blocker_id and followee_id = new.blocked_id)
                              or (follower_id = new.blocked_id and followee_id = new.blocker_id);
  return new;
end $$;
create trigger blocks_after_insert after insert on public.blocks
  for each row execute function public.blocks_cleanup();

-- Following a blocked/blocking user is impossible.
create or replace function public.follows_guard()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if public.is_blocked_between(new.follower_id, new.followee_id) then
    raise exception 'cannot follow this account' using errcode = '42501';
  end if;
  return new;
end $$;
create trigger user_follows_guard before insert on public.user_follows
  for each row execute function public.follows_guard();

-- Users cannot self-verify a skill: verification fields change only via admin functions.
create or replace function public.user_skills_protect()
returns trigger language plpgsql as $$
begin
  if current_user in ('authenticated', 'anon') then
    if tg_op = 'INSERT' then
      new.verification_status := 'not_verified';
      new.verified_at := null;
    elsif new.verification_status is distinct from old.verification_status
       or new.verified_at is distinct from old.verified_at
       or new.user_id is distinct from old.user_id
       or new.skill_id is distinct from old.skill_id then
      raise exception 'verification fields are managed by administrators' using errcode = '42501';
    end if;
  end if;
  return new;
end $$;
create trigger user_skills_protect before insert or update on public.user_skills
  for each row execute function public.user_skills_protect();

-- Admin role grants are audited and only by holders of admins.manage.
create or replace function public.admin_grant_role(target uuid, role_name text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.has_admin_permission('admins.manage') then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  insert into admin_members (user_id, role_id, granted_by)
  select target, r.id, auth.uid() from admin_roles r where r.name = role_name
  on conflict do nothing;
end $$;

-- ---------------------------------------------------------------------------
-- Grants: start from nothing, then grant the minimum.
-- ---------------------------------------------------------------------------
revoke all on all tables in schema public from anon, authenticated;
-- Function EXECUTE stays default: every exposed function re-checks auth.uid()/permissions itself.
revoke execute on function public.admin_grant_role(uuid, text) from public, anon;
grant usage on schema public to anon, authenticated;

-- Public read-only reference/profile data
grant select on public.profiles, public.profile_locations, public.profile_links, public.profile_achievements,
  public.languages, public.profile_languages, public.categories, public.skills, public.user_skills,
  public.user_follows, public.category_follows to anon, authenticated;

-- Profiles: users may edit only presentation fields (never account_type, status, age_confirmed_at)
grant update (username, display_name, bio, avatar_key, headline, open_to_opportunities, preferred_locale, onboarding_completed_at)
  on public.profiles to authenticated;

grant insert, update, delete on public.profile_locations, public.profile_links, public.profile_achievements,
  public.profile_languages, public.user_follows, public.category_follows, public.user_interests to authenticated;
grant select on public.user_interests, public.profile_settings, public.blocks to authenticated;
grant update (message_permission) on public.profile_settings to authenticated;
grant insert, delete on public.blocks to authenticated;
grant insert (user_id, skill_id, description, level, position) on public.user_skills to authenticated;
grant update (description, level, position, archived_at) on public.user_skills to authenticated;
grant select, insert on public.skill_suggestions to authenticated;
grant select on public.admin_roles, public.admin_permissions, public.admin_role_permissions, public.admin_members to authenticated;
grant insert, update on public.categories, public.skills to authenticated; -- RLS restricts to taxonomy admins
grant update (status, resolved_skill_id, reviewed_by, reviewed_at) on public.skill_suggestions to authenticated;

grant execute on function public.has_admin_permission(text), public.is_admin(), public.can_view_profile(uuid),
  public.is_blocked_between(uuid, uuid), public.is_active_user(), public.add_business_days(timestamptz, int) to anon, authenticated;
grant execute on function public.admin_grant_role(uuid, text) to authenticated;

-- ---------------------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.profile_locations enable row level security;
alter table public.profile_links enable row level security;
alter table public.profile_achievements enable row level security;
alter table public.profile_settings enable row level security;
alter table public.languages enable row level security;
alter table public.profile_languages enable row level security;
alter table public.admin_permissions enable row level security;
alter table public.admin_roles enable row level security;
alter table public.admin_role_permissions enable row level security;
alter table public.admin_members enable row level security;
alter table public.categories enable row level security;
alter table public.skills enable row level security;
alter table public.skill_suggestions enable row level security;
alter table public.user_skills enable row level security;
alter table public.category_follows enable row level security;
alter table public.user_follows enable row level security;
alter table public.user_interests enable row level security;
alter table public.blocks enable row level security;

-- Profiles: public (BR-03), minus suspended/blocked
create policy profiles_select on public.profiles for select using (public.can_view_profile(id));
create policy profiles_update_own on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

-- Optional details: visible when public or to the owner (BR-04)
create policy locations_select on public.profile_locations for select
  using (user_id = auth.uid() or (is_public and public.can_view_profile(user_id)));
create policy locations_write on public.profile_locations for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy links_select on public.profile_links for select
  using (user_id = auth.uid() or (is_public and public.can_view_profile(user_id)));
create policy links_write on public.profile_links for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy achievements_select on public.profile_achievements for select
  using (user_id = auth.uid() or (is_public and public.can_view_profile(user_id)));
create policy achievements_write on public.profile_achievements for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy profile_languages_select on public.profile_languages for select using (public.can_view_profile(user_id));
create policy profile_languages_write on public.profile_languages for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Settings: owner only
create policy settings_own on public.profile_settings for select to authenticated using (user_id = auth.uid());
create policy settings_update on public.profile_settings for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Reference data
create policy languages_read on public.languages for select using (true);
create policy categories_read on public.categories for select using (is_active or public.has_admin_permission('taxonomy.manage'));
create policy categories_admin_ins on public.categories for insert to authenticated with check (public.has_admin_permission('taxonomy.manage'));
create policy categories_admin_upd on public.categories for update to authenticated
  using (public.has_admin_permission('taxonomy.manage')) with check (public.has_admin_permission('taxonomy.manage'));
create policy skills_read on public.skills for select using (is_active or public.has_admin_permission('taxonomy.manage'));
create policy skills_admin_ins on public.skills for insert to authenticated with check (public.has_admin_permission('taxonomy.manage'));
create policy skills_admin_upd on public.skills for update to authenticated
  using (public.has_admin_permission('taxonomy.manage')) with check (public.has_admin_permission('taxonomy.manage'));

create policy suggestions_select on public.skill_suggestions for select to authenticated
  using (user_id = auth.uid() or public.has_admin_permission('taxonomy.manage'));
create policy suggestions_insert on public.skill_suggestions for insert to authenticated
  with check (user_id = auth.uid() and status = 'pending' and public.is_active_user());
create policy suggestions_review on public.skill_suggestions for update to authenticated
  using (public.has_admin_permission('taxonomy.manage')) with check (public.has_admin_permission('taxonomy.manage'));

-- Admin tables: visible only to admins; written only via functions / service role
create policy admin_perms_read on public.admin_permissions for select to authenticated using (public.is_admin());
create policy admin_roles_read on public.admin_roles for select to authenticated using (public.is_admin());
create policy admin_rp_read on public.admin_role_permissions for select to authenticated using (public.is_admin());
create policy admin_members_read on public.admin_members for select to authenticated
  using (user_id = auth.uid() or public.has_admin_permission('admins.manage'));

-- Skills on profiles: public when not archived (BR-05, BR-32)
create policy user_skills_select on public.user_skills for select
  using (user_id = auth.uid() or (archived_at is null and public.can_view_profile(user_id)));
create policy user_skills_insert on public.user_skills for insert to authenticated
  with check (user_id = auth.uid() and public.is_active_user()
              and exists (select 1 from public.profiles p where p.id = auth.uid() and p.account_type = 'individual'));
create policy user_skills_update on public.user_skills for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Follows (BR-07)
create policy user_follows_select on public.user_follows for select
  using (public.can_view_profile(follower_id) and public.can_view_profile(followee_id));
create policy user_follows_insert on public.user_follows for insert to authenticated
  with check (follower_id = auth.uid() and public.is_active_user() and public.can_view_profile(followee_id));
create policy user_follows_delete on public.user_follows for delete to authenticated using (follower_id = auth.uid());
create policy category_follows_select on public.category_follows for select using (public.can_view_profile(user_id));
create policy category_follows_write on public.category_follows for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy interests_own on public.user_interests for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Blocks: private to the blocker (BR-29)
create policy blocks_select on public.blocks for select to authenticated using (blocker_id = auth.uid());
create policy blocks_insert on public.blocks for insert to authenticated with check (blocker_id = auth.uid());
create policy blocks_delete on public.blocks for delete to authenticated using (blocker_id = auth.uid());
