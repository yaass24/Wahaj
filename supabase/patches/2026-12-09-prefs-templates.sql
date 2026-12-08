-- WAHAJ patch: notification preferences + profile templates (0020). SAFE TO RE-RUN. Run AFTER 2026-12-09-reviews.sql.

-- WAHAJ — 0020: notification preferences (social events), profile templates.
alter table public.profile_settings add column if not exists notify_follows boolean not null default true;
alter table public.profile_settings add column if not exists notify_likes boolean not null default true;
alter table public.profile_settings add column if not exists notify_comments boolean not null default true;
grant update (notify_follows, notify_likes, notify_comments) on public.profile_settings to authenticated;
create or replace function public.notifications_prefs()
returns trigger language plpgsql security definer set search_path = public as $$
declare ps profile_settings;
begin
  select * into ps from profile_settings where user_id = new.user_id;
  if ps.user_id is not null and ((new.kind = 'follow' and not ps.notify_follows) or (new.kind = 'like' and not ps.notify_likes) or (new.kind = 'comment' and not ps.notify_comments)) then
    return null; -- recipient opted out of this social event; system/decision notifications are always delivered
  end if;
  return new;
end $$;
drop trigger if exists notifications_prefs on public.notifications;
create trigger notifications_prefs before insert on public.notifications for each row execute function public.notifications_prefs();
revoke execute on function public.notifications_prefs() from public, anon, authenticated;

alter table public.profiles add column if not exists profile_template text not null default 'classic' check (profile_template in ('classic', 'minimal', 'creative', 'professional'));
grant update (profile_template) on public.profiles to authenticated;
