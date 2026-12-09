-- WAHAJ patch: security hardening (0021). SAFE TO RE-RUN. Supabase → SQL Editor → Run. Requires 2026-12-09-ALL.sql applied first.

-- WAHAJ — 0021: security hardening from the 2026-12-09 audit.
-- F-02 (A01/BOLA): can_message(sender, recipient) was executable by anyone for arbitrary users, revealing block
-- relationships and message settings between third parties. It now answers only for the caller as sender.
-- Also honours 'verified_companies' now that company verification exists.
create or replace function public.can_message(sender uuid, recipient uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select sender is not null and recipient is not null and sender <> recipient
    and sender = auth.uid()
    and exists (select 1 from profiles where id = sender and status = 'active' and age_confirmed_at is not null)
    and exists (select 1 from profiles where id = recipient and status in ('active', 'restricted'))
    and not public.is_blocked_between(sender, recipient)
    and coalesce((select case s.message_permission
                    when 'everyone' then true
                    when 'following' then exists (select 1 from user_follows f where f.follower_id = recipient and f.followee_id = sender)
                    when 'verified_companies' then public.is_verified_company(sender)
                    else false end
                  from profile_settings s where s.user_id = recipient), false);
$$;
revoke execute on function public.can_message(uuid, uuid) from anon;

-- F-03 (API4 / A06): unrestricted resource consumption — per-user write quotas on tables that had none.
-- Args: owner column, max rows, window ('1 hour' | '24 hours' | 'total').
create or replace function public.quota_guard()
returns trigger language plpgsql security definer set search_path = public as $$
declare n int; col text := tg_argv[0]; lim int := tg_argv[1]::int; win text := tg_argv[2];
begin
  if auth.uid() is null then return new; end if; -- service role / migrations
  if win = 'total' then
    execute format('select count(*) from %I.%I where %I = $1', tg_table_schema, tg_table_name, col) into n using auth.uid();
  else
    execute format('select count(*) from %I.%I where %I = $1 and created_at > now() - $2::interval', tg_table_schema, tg_table_name, col) into n using auth.uid(), win;
  end if;
  if n >= lim then raise exception 'rate limit reached, please try again later' using errcode = '54000'; end if;
  return new;
end $$;
revoke execute on function public.quota_guard() from public, anon, authenticated;
do $$ declare r record; begin
  for r in select * from (values
    ('user_follows', 'follower_id', 200, '1 hour'), ('work_likes', 'user_id', 600, '1 hour'), ('bookmarks', 'user_id', 300, '1 hour'),
    ('boards', 'owner_id', 200, 'total'), ('skill_suggestions', 'user_id', 10, '24 hours'), ('applications', 'applicant_id', 30, '24 hours'),
    ('saved_candidates', 'company_id', 300, '1 hour'), ('profile_links', 'user_id', 20, 'total'), ('profile_achievements', 'user_id', 100, 'total'),
    ('blocks', 'blocker_id', 200, '24 hours'), ('company_verification_requests', 'company_id', 5, '24 hours')) as v(tbl, col, lim, win)
  loop
    execute format('drop trigger if exists %I on public.%I', r.tbl || '_quota', r.tbl);
    execute format('create trigger %I before insert on public.%I for each row execute function public.quota_guard(%L, %L, %L)', r.tbl || '_quota', r.tbl, r.col, r.lim, r.win);
  end loop;
end $$;

-- F-04 (A07): username-login Edge Function runs from one server IP, so Supabase's per-IP auth limits do not
-- protect individual accounts. Server-side throttle table (service role only; RLS on, no policies, no grants).
create table if not exists public.login_attempts (
  id bigint generated always as identity primary key,
  key_hash text not null check (char_length(key_hash) = 64),
  created_at timestamptz not null default now()
);
create index if not exists login_attempts_key on public.login_attempts (key_hash, created_at desc);
alter table public.login_attempts enable row level security;
revoke all on public.login_attempts from public, anon, authenticated;
