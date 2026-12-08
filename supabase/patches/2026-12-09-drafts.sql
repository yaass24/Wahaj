-- WAHAJ patch: work drafts + languages (0017). SAFE TO RE-RUN. Run AFTER 2026-12-09-admin-portal.sql.

-- WAHAJ — 0017: work drafts (owner-only until published), more profile languages.
alter table public.works add column if not exists status public.work_status not null default 'published';
create index if not exists works_owner_status on public.works (owner_id, status);
create or replace function public.can_view_work(w public.works)
returns boolean language sql stable security definer set search_path = public as $$
  select w.owner_id = auth.uid()
      or public.has_admin_permission('moderation.manage')
      or (w.status = 'published' and w.visibility = 'public' and w.moderation = 'active' and public.can_view_profile(w.owner_id));
$$;
grant insert (status) on public.works to authenticated;
grant update (status) on public.works to authenticated;
insert into public.languages (code, name_ar, name_en) values
  ('fr','الفرنسية','French'),('es','الإسبانية','Spanish'),('de','الألمانية','German'),('tr','التركية','Turkish'),('ur','الأردية','Urdu'),
  ('hi','الهندية','Hindi'),('fa','الفارسية','Persian'),('zh','الصينية','Chinese'),('ja','اليابانية','Japanese'),('ko','الكورية','Korean'),
  ('id','الإندونيسية','Indonesian'),('tl','الفلبينية','Filipino'),('bn','البنغالية','Bengali'),('ru','الروسية','Russian'),('it','الإيطالية','Italian')
on conflict do nothing;
