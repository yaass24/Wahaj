-- WAHAJ one-shot setup for a NEW Supabase project. Paste into Supabase → SQL Editor → Run.
-- Generated from supabase/migrations (do not edit by hand).

-- ===== supabase/migrations/20261208000100_extensions_and_types.sql
-- WAHAJ | وهج — 0001: extensions, enums, utility functions
-- All schema changes go through migrations. Never edit production by hand.

create extension if not exists pgcrypto;
create extension if not exists pg_trgm;
create extension if not exists citext;

-- ---------------------------------------------------------------------------
-- Enumerated types
-- ---------------------------------------------------------------------------
create type public.account_type as enum ('individual', 'company');
create type public.account_status as enum ('active', 'restricted', 'suspended', 'pending_deletion');
create type public.visibility as enum ('public', 'private');
create type public.experience_level as enum ('beginner', 'intermediate', 'advanced', 'professional');
create type public.work_status as enum ('draft', 'published');
create type public.moderation_state as enum ('active', 'removed');
create type public.media_kind as enum ('image', 'video', 'audio', 'document', 'text', 'link');
create type public.skill_verification_status as enum (
  'not_verified', 'pending_review', 'under_review', 'additional_evidence_required', 'verified', 'rejected'
);
create type public.verification_request_status as enum (
  'pending_review', 'under_review', 'additional_evidence_required', 'verified', 'rejected', 'cancelled'
);
create type public.company_verification_status as enum (
  'unverified', 'pending', 'under_review', 'additional_information_required', 'verified', 'rejected', 'suspended'
);
create type public.company_request_status as enum (
  'pending', 'under_review', 'additional_information_required', 'verified', 'rejected', 'cancelled'
);
create type public.permission_request_kind as enum ('review', 'recommendation');
create type public.permission_request_status as enum ('pending', 'accepted', 'rejected', 'completed', 'cancelled');
create type public.opportunity_type as enum ('employment', 'freelance', 'collaboration', 'volunteering', 'competition');
create type public.opportunity_status as enum ('draft', 'published', 'closed', 'archived');
create type public.work_arrangement as enum ('remote', 'on_site', 'hybrid');
create type public.application_status as enum ('submitted', 'under_review', 'shortlisted', 'accepted', 'rejected', 'withdrawn');
create type public.message_permission as enum ('everyone', 'following', 'verified_companies', 'nobody');
create type public.report_target as enum ('work', 'post', 'comment', 'profile', 'message', 'opportunity', 'company');
create type public.report_reason as enum (
  'sexual_content', 'harassment', 'threats', 'impersonation', 'spam', 'fraud',
  'copyright', 'illegal_content', 'privacy_violation', 'exploitative_content', 'other'
);
create type public.report_status as enum ('open', 'in_review', 'actioned', 'dismissed');
create type public.data_request_type as enum ('account_deletion', 'data_deletion', 'data_access');
create type public.data_request_status as enum ('pending', 'processing', 'completed', 'cancelled', 'rejected');
create type public.company_member_role as enum ('owner', 'recruiter');
create type public.suggestion_status as enum ('pending', 'accepted', 'rejected', 'merged');

-- ---------------------------------------------------------------------------
-- Utility functions
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

-- Business days for the GCC: weekend is Friday (5) and Saturday (6).
-- Used for the verification review target (BR-14: 2–5 business days).
-- Public holidays are not modelled in the MVP (see docs/DECISION_LOG.md).
create or replace function public.add_business_days(start_at timestamptz, days int)
returns timestamptz language plpgsql immutable as $$
declare
  d timestamptz := start_at;
  added int := 0;
begin
  if days < 0 then
    raise exception 'days must be >= 0';
  end if;
  while added < days loop
    d := d + interval '1 day';
    if extract(isodow from d at time zone 'Asia/Riyadh') not in (5, 6) then
      added := added + 1;
    end if;
  end loop;
  return d;
end $$;

-- ===== supabase/migrations/20261208000200_accounts_taxonomy.sql
-- WAHAJ — 0002: accounts, settings, administration, taxonomy, skills

-- ---------------------------------------------------------------------------
-- Profiles (one per auth user). Public by design (BR-03).
-- Email and credentials stay in auth.users and are never copied here.
-- ---------------------------------------------------------------------------
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  account_type public.account_type not null default 'individual',
  status public.account_status not null default 'active',
  username citext not null unique
    check (username ~ '^[a-z0-9_]{3,30}$'),
  display_name text not null check (char_length(display_name) between 1 and 80),
  bio text check (char_length(bio) <= 1000),
  avatar_key text,
  headline text check (char_length(headline) <= 120),
  open_to_opportunities boolean not null default false,
  preferred_locale text not null default 'ar' check (preferred_locale in ('ar', 'en')),
  age_confirmed_at timestamptz not null,
  onboarding_completed_at timestamptz,
  search_vector tsvector generated always as (
    setweight(to_tsvector('simple', coalesce(display_name, '')), 'A') ||
    setweight(to_tsvector('simple', coalesce(username::text, '')), 'A') ||
    setweight(to_tsvector('simple', coalesce(headline, '')), 'B') ||
    setweight(to_tsvector('simple', coalesce(bio, '')), 'C')
  ) stored,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index profiles_search_idx on public.profiles using gin (search_vector);
create index profiles_display_name_trgm on public.profiles using gin (display_name gin_trgm_ops);
create trigger profiles_updated_at before update on public.profiles
  for each row execute function public.set_updated_at();

-- Optional, user-controlled details (BR-04, section 37).
create table public.profile_locations (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  country_code char(2) check (country_code ~ '^[A-Z]{2}$'),
  city text check (char_length(city) <= 80),
  is_public boolean not null default true,
  updated_at timestamptz not null default now()
);
create index profile_locations_country_idx on public.profile_locations (country_code) where is_public;

create table public.profile_links (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  label text not null check (char_length(label) between 1 and 40),
  url text not null check (url ~* '^https://' and char_length(url) <= 500),
  is_public boolean not null default true,
  position int not null default 0,
  created_at timestamptz not null default now()
);
create index profile_links_user_idx on public.profile_links (user_id);

create table public.profile_achievements (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  kind text not null check (kind in ('achievement', 'certificate')),
  title text not null check (char_length(title) between 1 and 160),
  issuer text check (char_length(issuer) <= 160),
  achieved_on date,
  description text check (char_length(description) <= 1000),
  is_public boolean not null default true,
  created_at timestamptz not null default now()
);
create index profile_achievements_user_idx on public.profile_achievements (user_id);

create table public.profile_settings (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  message_permission public.message_permission not null default 'everyone',
  updated_at timestamptz not null default now()
);
create trigger profile_settings_updated_at before update on public.profile_settings
  for each row execute function public.set_updated_at();

create table public.languages (
  code text primary key check (code ~ '^[a-z]{2,3}$'),
  name_ar text not null,
  name_en text not null
);

create table public.profile_languages (
  user_id uuid not null references public.profiles (id) on delete cascade,
  language_code text not null references public.languages (code),
  proficiency text not null default 'fluent' check (proficiency in ('basic', 'conversational', 'fluent', 'native')),
  primary key (user_id, language_code)
);

-- ---------------------------------------------------------------------------
-- Administration (role-based, server controlled; never trusted from client)
-- ---------------------------------------------------------------------------
create table public.admin_permissions (
  code text primary key,
  description text not null
);

create table public.admin_roles (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  description text,
  created_at timestamptz not null default now()
);

create table public.admin_role_permissions (
  role_id uuid not null references public.admin_roles (id) on delete cascade,
  permission_code text not null references public.admin_permissions (code) on delete cascade,
  primary key (role_id, permission_code)
);

create table public.admin_members (
  user_id uuid not null references public.profiles (id) on delete cascade,
  role_id uuid not null references public.admin_roles (id) on delete restrict,
  granted_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  primary key (user_id, role_id)
);

insert into public.admin_permissions (code, description) values
  ('accounts.manage', 'Search, restrict, suspend and restore accounts'),
  ('verification.skills', 'Review skill verification requests and private evidence'),
  ('verification.companies', 'Review company verification requests and documents'),
  ('taxonomy.manage', 'Manage categories, subcategories, skills and suggestions'),
  ('moderation.manage', 'Review reports and moderate content'),
  ('admins.manage', 'Grant and revoke administrative roles'),
  ('audit.read', 'Read audit logs'),
  ('data_requests.manage', 'Process data access and deletion requests');

insert into public.admin_roles (name, description) values
  ('super_admin', 'All permissions'),
  ('verifier', 'Skill and company verification'),
  ('moderator', 'Content moderation and reports');

insert into public.admin_role_permissions (role_id, permission_code)
select r.id, p.code from public.admin_roles r cross join public.admin_permissions p where r.name = 'super_admin';
insert into public.admin_role_permissions (role_id, permission_code)
select r.id, p.code from public.admin_roles r join public.admin_permissions p
  on p.code in ('verification.skills', 'verification.companies') where r.name = 'verifier';
insert into public.admin_role_permissions (role_id, permission_code)
select r.id, p.code from public.admin_roles r join public.admin_permissions p
  on p.code in ('moderation.manage', 'accounts.manage') where r.name = 'moderator';

-- ---------------------------------------------------------------------------
-- Talent taxonomy: Category -> Subcategory -> Skill (section 21)
-- ---------------------------------------------------------------------------
create table public.categories (
  id uuid primary key default gen_random_uuid(),
  parent_id uuid references public.categories (id) on delete restrict,
  slug text not null unique check (slug ~ '^[a-z0-9-]{2,60}$'),
  name_ar text not null check (char_length(name_ar) between 1 and 80),
  name_en text not null check (char_length(name_en) between 1 and 80),
  description_ar text,
  description_en text,
  icon text, -- Lucide icon name; categories are rendered as neutral components (no colour accents)
  is_active boolean not null default true,
  position int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (parent_id is null or parent_id <> id)
);
create index categories_parent_idx on public.categories (parent_id);
create unique index categories_name_en_uniq on public.categories (coalesce(parent_id, '00000000-0000-0000-0000-000000000000'::uuid), lower(name_en));
create unique index categories_name_ar_uniq on public.categories (coalesce(parent_id, '00000000-0000-0000-0000-000000000000'::uuid), name_ar);
create trigger categories_updated_at before update on public.categories
  for each row execute function public.set_updated_at();

-- Only two levels: a subcategory's parent must itself be top-level.
create or replace function public.categories_enforce_depth()
returns trigger language plpgsql as $$
begin
  if new.parent_id is not null and exists (
    select 1 from public.categories c where c.id = new.parent_id and c.parent_id is not null
  ) then
    raise exception 'categories support two levels (category -> subcategory)' using errcode = '23514';
  end if;
  return new;
end $$;
create trigger categories_depth before insert or update on public.categories
  for each row execute function public.categories_enforce_depth();

create table public.skills (
  id uuid primary key default gen_random_uuid(),
  category_id uuid not null references public.categories (id) on delete restrict,
  slug text not null unique check (slug ~ '^[a-z0-9-]{2,80}$'),
  name_ar text not null check (char_length(name_ar) between 1 and 80),
  name_en text not null check (char_length(name_en) between 1 and 80),
  is_active boolean not null default true,
  merged_into uuid references public.skills (id) on delete set null,
  search_vector tsvector generated always as (
    to_tsvector('simple', coalesce(name_ar, '') || ' ' || coalesce(name_en, ''))
  ) stored,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (merged_into is null or merged_into <> id)
);
create unique index skills_name_en_uniq on public.skills (lower(name_en));
create unique index skills_name_ar_uniq on public.skills (name_ar);
create index skills_category_idx on public.skills (category_id);
create index skills_search_idx on public.skills using gin (search_vector);
create index skills_name_trgm on public.skills using gin ((name_ar || ' ' || name_en) gin_trgm_ops);
create trigger skills_updated_at before update on public.skills
  for each row execute function public.set_updated_at();

create table public.skill_suggestions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  category_id uuid references public.categories (id) on delete set null,
  name text not null check (char_length(name) between 2 and 80),
  note text check (char_length(note) <= 500),
  status public.suggestion_status not null default 'pending',
  resolved_skill_id uuid references public.skills (id) on delete set null,
  reviewed_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  reviewed_at timestamptz
);
create index skill_suggestions_status_idx on public.skill_suggestions (status, created_at);

-- A user's skill. Removal is a soft archive so verification and audit
-- history is preserved (section 23).
create table public.user_skills (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  skill_id uuid not null references public.skills (id) on delete restrict,
  description text check (char_length(description) <= 1000),
  level public.experience_level not null default 'beginner', -- self-reported
  verification_status public.skill_verification_status not null default 'not_verified',
  verified_at timestamptz,
  position int not null default 0,
  archived_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index user_skills_active_uniq on public.user_skills (user_id, skill_id) where archived_at is null;
create index user_skills_skill_idx on public.user_skills (skill_id) where archived_at is null;
create index user_skills_verified_idx on public.user_skills (skill_id, verification_status) where archived_at is null;
create trigger user_skills_updated_at before update on public.user_skills
  for each row execute function public.set_updated_at();

create table public.category_follows (
  user_id uuid not null references public.profiles (id) on delete cascade,
  category_id uuid not null references public.categories (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, category_id)
);
create index category_follows_category_idx on public.category_follows (category_id);

create table public.user_follows (
  follower_id uuid not null references public.profiles (id) on delete cascade,
  followee_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (follower_id, followee_id),
  check (follower_id <> followee_id)
);
create index user_follows_followee_idx on public.user_follows (followee_id);

create table public.user_interests (
  user_id uuid not null references public.profiles (id) on delete cascade,
  category_id uuid not null references public.categories (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, category_id)
);

create table public.blocks (
  blocker_id uuid not null references public.profiles (id) on delete cascade,
  blocked_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);
create index blocks_blocked_idx on public.blocks (blocked_id);

-- ===== supabase/migrations/20261208000300_security_rls.sql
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

-- ===== supabase/migrations/20261208000400_oauth_age_gate.sql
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

-- ===== starter taxonomy (safe reference data, no personal info)
insert into public.categories (slug, name_ar, name_en, icon, position) values
 ('art','الفن والرسم','Art & illustration','palette',1),
 ('design','التصميم','Design','pen-tool',2),
 ('photography','التصوير','Photography','camera',3),
 ('music','الموسيقى والصوت','Music & audio','music',4),
 ('writing','الكتابة واللغات','Writing & languages','book-open',5),
 ('technology','التقنية والبرمجة','Technology & programming','code',6),
 ('science','العلوم والبحث','Science & research','flask-conical',7),
 ('sports','الرياضة واللياقة','Sports & fitness','dumbbell',8),
 ('crafts','الحرف اليدوية','Crafts & handmade','scissors',9),
 ('business','الأعمال وريادة الأعمال','Business & entrepreneurship','briefcase',10)
on conflict (slug) do nothing;
insert into public.skills (category_id, slug, name_ar, name_en)
select c.id, v.slug, v.ar, v.en from (values
 ('art','digital-painting','رسم رقمي','Digital painting'),('art','arabic-calligraphy','خط عربي','Arabic calligraphy'),
 ('design','brand-identity','تصميم هوية','Brand identity'),('design','ui-ux','تصميم واجهات وتجربة مستخدم','UI/UX design'),
 ('photography','portrait-photography','تصوير بورتريه','Portrait photography'),('photography','landscape-photography','تصوير طبيعة','Landscape photography'),
 ('music','oud','عزف العود','Oud'),('music','voice-over','تعليق صوتي','Voice-over'),
 ('writing','poetry','شعر','Poetry'),('writing','translation','ترجمة','Translation'),
 ('technology','web-development','تطوير الويب','Web development'),('technology','data-analysis','تحليل البيانات','Data analysis'),
 ('science','scientific-research','بحث علمي','Scientific research'),('sports','football','كرة القدم','Football'),
 ('crafts','sadu-weaving','نسيج السدو','Sadu weaving'),('business','marketing','تسويق','Marketing')
) as v(cat, slug, ar, en) join public.categories c on c.slug = v.cat
on conflict (slug) do nothing;
insert into public.languages (code, name_ar, name_en) values ('ar','العربية','Arabic'),('en','الإنجليزية','English') on conflict do nothing;
