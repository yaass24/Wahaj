-- WAHAJ patch: image renditions (thumbnail + size + placeholder colour) (0023). SAFE TO RE-RUN.

-- WAHAJ — 0023: image renditions for fast feeds (thumbnail + full), intrinsic size and placeholder colour.
alter table public.works add column if not exists thumb_path text;
alter table public.works add column if not exists image_w int check (image_w between 1 and 10000);
alter table public.works add column if not exists image_h int check (image_h between 1 and 10000);
alter table public.works add column if not exists image_color text check (image_color ~ '^#[0-9a-f]{6}$');
alter table public.works drop constraint if exists works_thumb_path_check;
alter table public.works add constraint works_thumb_path_check check (thumb_path is null or (thumb_path ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}_t\.(jpg|webp)$' and split_part(thumb_path, '/', 1) = owner_id::text));
grant insert (thumb_path, image_w, image_h, image_color) on public.works to authenticated;
grant update (thumb_path, image_w, image_h, image_color) on public.works to authenticated;
drop policy if exists works_images_read on storage.objects;
create policy works_images_read on storage.objects for select to anon, authenticated
  using (bucket_id = 'works' and (
    (storage.foldername(name))[1] = auth.uid()::text
    or exists (select 1 from public.works w where (w.image_path = storage.objects.name or w.thumb_path = storage.objects.name or w.media_path = storage.objects.name) and public.can_view_work(w))));
