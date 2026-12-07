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
