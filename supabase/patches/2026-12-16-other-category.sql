-- WAHAJ — 0027: «أخرى / Other» talent type (owner 2026-12-16: «والهوايات مادري مواهب نحط اخرى»).
-- Data only: one reference row in public.categories, placed last. No table, column, grant or policy changes.
-- Safe to run more than once: an existing 'other' row (for example one an admin added by hand) is left as it is.
insert into public.categories (slug, name_ar, name_en, icon, position)
values ('other', 'أخرى', 'Other', 'sparkles', 999)
on conflict (slug) do nothing;
