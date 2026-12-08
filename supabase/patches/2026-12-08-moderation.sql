-- WAHAJ patch: moderation actions + append-only moderation log (0011). SAFE TO RE-RUN. Supabase → SQL Editor → Run.

-- WAHAJ — 0011: moderator account actions + immutable moderation log.
create table if not exists public.moderation_log (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles (id) on delete set null,
  action text not null check (action in ('suspend', 'restore', 'remove_work', 'restore_work', 'dismiss_report', 'action_report')),
  target_profile uuid, target_work uuid, report_id uuid,
  reason text check (char_length(reason) <= 1000),
  created_at timestamptz not null default now()
);
create or replace function public.moderation_log_immutable()
returns trigger language plpgsql as $$ begin raise exception 'moderation log is append-only' using errcode = '42501'; end $$;
drop trigger if exists moderation_log_no_change on public.moderation_log;
create trigger moderation_log_no_change before update or delete on public.moderation_log for each row execute function public.moderation_log_immutable();

create or replace function public.admin_moderate(action text, report uuid default null, target_profile uuid default null, target_work uuid default null, reason text default null)
returns void language plpgsql security definer set search_path = public as $$
begin
  if action in ('suspend', 'restore') then
    if not public.has_admin_permission('accounts.manage') then raise exception 'forbidden' using errcode = '42501'; end if;
    if target_profile = auth.uid() then raise exception 'cannot moderate yourself' using errcode = '22023'; end if;
    update profiles set status = case when action = 'suspend' then 'suspended'::account_status else 'active'::account_status end where id = target_profile;
  elsif action in ('remove_work', 'restore_work') then
    if not public.has_admin_permission('moderation.manage') then raise exception 'forbidden' using errcode = '42501'; end if;
    update works set moderation = case when action = 'remove_work' then 'removed'::moderation_state else 'active'::moderation_state end where id = target_work;
  elsif action in ('dismiss_report', 'action_report') then
    if not public.has_admin_permission('moderation.manage') then raise exception 'forbidden' using errcode = '42501'; end if;
  else raise exception 'unknown action' using errcode = '22023'; end if;
  if report is not null then
    update reports set status = case when action = 'dismiss_report' then 'dismissed'::report_status else 'actioned'::report_status end,
      handled_by = auth.uid(), handled_at = now(), resolution = left(coalesce(reason, action), 1000) where id = report;
  end if;
  insert into moderation_log (actor_id, action, target_profile, target_work, report_id, reason) values (auth.uid(), action, target_profile, target_work, report, left(reason, 1000));
end $$;

alter table public.moderation_log enable row level security;
drop policy if exists moderation_log_read on public.moderation_log;
create policy moderation_log_read on public.moderation_log for select to authenticated using (public.has_admin_permission('audit.read') or public.has_admin_permission('moderation.manage'));
grant select on public.moderation_log to authenticated;
revoke execute on function public.moderation_log_immutable() from public, anon, authenticated;
revoke execute on function public.admin_moderate(text, uuid, uuid, uuid, text) from public, anon;
grant execute on function public.admin_moderate(text, uuid, uuid, uuid, text) to authenticated;
