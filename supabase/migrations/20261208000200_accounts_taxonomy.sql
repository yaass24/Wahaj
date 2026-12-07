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
