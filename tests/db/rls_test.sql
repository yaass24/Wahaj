-- RLS / authorization tests. Run after migrations (tests/db/run.sh). Any failed assertion aborts with an error.
\set ON_ERROR_STOP 1
create or replace function pg_temp.as_user(uid uuid) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', coalesce(uid::text, ''), false); execute 'set role ' || case when uid is null then 'anon' else 'authenticated' end; end $$;
create or replace function pg_temp.expect_fail(sql text, label text) returns void language plpgsql as $$
begin
  begin execute sql; exception when others then raise notice 'PASS (denied): %', label; return; end;
  raise exception 'FAIL: expected denial: %', label;
end $$;
create or replace function pg_temp.check(ok boolean, label text) returns void language plpgsql as $$
begin if not coalesce(ok, false) then raise exception 'FAIL: %', label; end if; raise notice 'PASS: %', label; end $$;

-- test helpers are new functions, so secure defaults (0006) apply: grant them explicitly
grant execute on function pg_temp.as_user(uuid), pg_temp.expect_fail(text, text), pg_temp.check(boolean, text) to public;

-- Fixtures (superuser)
insert into auth.users (id, email, raw_user_meta_data) values
 ('11111111-1111-1111-1111-111111111111', 'a@test.local', '{"age_confirmed":true,"terms_version":"2026-12-08","username":"noura","display_name":"نورة"}'),
 ('22222222-2222-2222-2222-222222222222', 'b@test.local', '{"age_confirmed":true,"terms_version":"2026-12-08","username":"khalid","account_type":"admin"}'),
 ('33333333-3333-3333-3333-333333333333', 'c@test.local', '{"age_confirmed":true,"terms_version":"2026-12-08","username":"acme","account_type":"company"}'),
 ('44444444-4444-4444-4444-444444444444', 'd@test.local', '{"age_confirmed":true,"terms_version":"2026-12-08","username":"admin1"}');
insert into admin_members (user_id, role_id) select '44444444-4444-4444-4444-444444444444', id from admin_roles where name = 'super_admin';
insert into categories (id, slug, name_ar, name_en) values ('aaaaaaaa-0000-0000-0000-000000000001', 'photography', 'تصوير', 'Photography');
insert into skills (id, category_id, slug, name_ar, name_en) values ('bbbbbbbb-0000-0000-0000-000000000001', 'aaaaaaaa-0000-0000-0000-000000000001', 'portrait', 'تصوير بورتريه', 'Portrait photography');
insert into profile_locations (user_id, country_code, city, is_public) values ('11111111-1111-1111-1111-111111111111', 'SA', 'Riyadh', false);

insert into auth.users (id, email, raw_user_meta_data) values ('55555555-5555-5555-5555-555555555555', 'g@test.local', '{"full_name":"Google User","username":"g.user"}');
select pg_temp.check((select age_confirmed_at is null from profiles where id = '55555555-5555-5555-5555-555555555555'), 'Google signup creates unconfirmed profile');
select pg_temp.check((select account_type::text from profiles where username = 'khalid') = 'individual', 'client cannot self-assign admin/unknown account type');

-- Anonymous visitor
select pg_temp.as_user(null);
select pg_temp.check((select count(*) from profiles) = 5, 'profiles are public (BR-03)');
select pg_temp.check((select count(*) from profile_locations) = 0, 'hidden location not exposed (BR-04)');
select pg_temp.expect_fail($$select count(*) from profile_settings$$, 'anon cannot read settings');
select pg_temp.expect_fail($$select count(*) from admin_members$$, 'anon cannot read admin tables');
select pg_temp.expect_fail($$select status from profiles limit 1$$, 'anon cannot read account status');
select pg_temp.expect_fail($$select age_confirmed_at from profiles limit 1$$, 'anon cannot read age-confirmation time');
select pg_temp.expect_fail($$select is_blocked_between('11111111-1111-1111-1111-111111111111','22222222-2222-2222-2222-222222222222')$$, 'anon cannot probe block relationships');
select pg_temp.expect_fail($$select * from get_my_account()$$, 'anon cannot call get_my_account');
select pg_temp.expect_fail($$insert into user_follows values ('11111111-1111-1111-1111-111111111111','22222222-2222-2222-2222-222222222222')$$, 'anon cannot write');
reset role;

-- Individual user A
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select pg_temp.check((select count(*) from profile_locations) = 1, 'owner sees own hidden location');
select pg_temp.check((select age_confirmed_at is not null from get_my_account()), 'owner reads own private account fields');
select pg_temp.check((select count(*) from get_my_account()) = 1, 'get_my_account returns only own row');
select pg_temp.expect_fail($$select is_blocked_between(auth.uid(),'22222222-2222-2222-2222-222222222222')$$, 'users cannot probe block relationships');
select pg_temp.expect_fail($$update profiles set status = 'active', account_type = 'company' where id = auth.uid()$$, 'cannot change account_type/status');
update profiles set bio = 'مصورة' where id = '22222222-2222-2222-2222-222222222222';
select pg_temp.check((select bio from profiles where username='khalid') is null, 'cannot edit another profile');
insert into user_skills (user_id, skill_id, level) values (auth.uid(), 'bbbbbbbb-0000-0000-0000-000000000001', 'advanced');
select pg_temp.expect_fail($$update user_skills set verification_status = 'verified' where user_id = auth.uid()$$, 'cannot self-verify skill (BR-12)');
select pg_temp.expect_fail($$insert into user_skills (user_id, skill_id) values ('22222222-2222-2222-2222-222222222222','bbbbbbbb-0000-0000-0000-000000000001')$$, 'cannot add skill to another user');
select pg_temp.expect_fail($$insert into skills (category_id, slug, name_ar, name_en) values ('aaaaaaaa-0000-0000-0000-000000000001','x-skill','س','X')$$, 'non-admin cannot edit taxonomy');
select pg_temp.expect_fail($$select admin_grant_role(auth.uid(), 'super_admin')$$, 'cannot self-grant admin');
insert into user_follows values (auth.uid(), '22222222-2222-2222-2222-222222222222');
select pg_temp.check((select count(*) from user_follows) = 1, 'can follow (BR-07)');
reset role;

-- Google user before/after age confirmation
select pg_temp.as_user('55555555-5555-5555-5555-555555555555');
select pg_temp.expect_fail($$insert into user_skills (user_id, skill_id) values (auth.uid(),'bbbbbbbb-0000-0000-0000-000000000001')$$, 'unconfirmed OAuth user cannot act');
select pg_temp.expect_fail($$select confirm_age_and_account_type(false)$$, 'under-18 refused');
select confirm_age_and_account_type(true);
select pg_temp.expect_fail($$insert into user_skills (user_id, skill_id) values (auth.uid(),'bbbbbbbb-0000-0000-0000-000000000001')$$, 'adult without terms acceptance cannot act');
select confirm_age_and_account_type(true, 'individual', '2026-12-08');
insert into user_skills (user_id, skill_id) values (auth.uid(),'bbbbbbbb-0000-0000-0000-000000000001');
select pg_temp.check(true, 'confirmed OAuth user can act');
reset role;

-- Company cannot add individual skills
select pg_temp.as_user('33333333-3333-3333-3333-333333333333');
select pg_temp.expect_fail($$insert into user_skills (user_id, skill_id) values (auth.uid(),'bbbbbbbb-0000-0000-0000-000000000001')$$, 'company account cannot add individual skills');
reset role;

-- User B blocks A
select pg_temp.as_user('22222222-2222-2222-2222-222222222222');
insert into blocks values (auth.uid(), '11111111-1111-1111-1111-111111111111');
select pg_temp.check((select count(*) from user_follows) = 0, 'block removes follows');
reset role;
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select pg_temp.check(not exists (select 1 from profiles where username = 'khalid'), 'blocked user cannot see blocker profile');
select pg_temp.expect_fail($$insert into user_follows values (auth.uid(), '22222222-2222-2222-2222-222222222222')$$, 'cannot follow after block');
select pg_temp.check((select count(*) from blocks) = 0, 'block list private to blocker');
reset role;

-- Admin
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
insert into skills (category_id, slug, name_ar, name_en) values ('aaaaaaaa-0000-0000-0000-000000000001', 'landscape', 'تصوير طبيعة', 'Landscape photography');
select pg_temp.check((select count(*) from skills) = 2, 'taxonomy admin can add skills');
select pg_temp.expect_fail($$insert into skills (category_id, slug, name_ar, name_en) values ('aaaaaaaa-0000-0000-0000-000000000001','dup','تصوير طبيعة','Dup')$$, 'duplicate skill names prevented');
reset role;
-- Suspended admin loses powers
update profiles set status = 'suspended' where id = '44444444-4444-4444-4444-444444444444';
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
select pg_temp.check(not public.is_admin(), 'suspended admin loses admin rights');
reset role;

-- ===== Audit 2026-12-08 additions =====
-- Metadata changed AFTER registration must not elevate privileges (trigger runs only on insert)
update auth.users set raw_user_meta_data = '{"account_type":"admin","is_admin":true,"role":"superuser"}' where id = '11111111-1111-1111-1111-111111111111';
select pg_temp.check((select account_type::text from profiles where id='11111111-1111-1111-1111-111111111111') = 'individual', 'post-signup metadata change does not alter account type');
select pg_temp.check(not exists (select 1 from admin_members where user_id='11111111-1111-1111-1111-111111111111'), 'metadata cannot create admin membership');
-- Unknown account_type value at signup falls back to individual
insert into auth.users (id, email, raw_user_meta_data) values ('66666666-6666-6666-6666-666666666666','x@test.local','{"age_confirmed":true,"terms_version":"2026-12-08","username":"x_user","account_type":"superuser"}');
select pg_temp.check((select account_type::text from profiles where id='66666666-6666-6666-6666-666666666666') = 'individual', 'invalid account_type rejected (falls back to individual)');
-- Malicious username in metadata is sanitised, never breaks signup
insert into auth.users (id, email, raw_user_meta_data) values ('77777777-7777-7777-7777-777777777777','y@test.local','{"age_confirmed":true,"terms_version":"2026-12-08","username":"<script>alert(1)</script>"}');
select pg_temp.check((select username::text from profiles where id='77777777-7777-7777-7777-777777777777') ~ '^[a-z0-9_]{3,30}$', 'metadata username sanitised to allowed charset');
insert into profile_links (user_id, label, url, is_public) values ('22222222-2222-2222-2222-222222222222','private','https://example.com/b',false);

select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
-- Ownership reassignment
select pg_temp.expect_fail($$update user_skills set user_id = '22222222-2222-2222-2222-222222222222' where user_id = auth.uid()$$, 'cannot reassign skill ownership');
insert into profile_links (user_id, label, url) values (auth.uid(), 'site', 'https://example.com');
select pg_temp.expect_fail($$update profile_links set user_id = '22222222-2222-2222-2222-222222222222' where user_id = auth.uid()$$, 'cannot reassign link ownership');
-- Unsafe URL schemes rejected by the database
select pg_temp.expect_fail($$insert into profile_links (user_id, label, url) values (auth.uid(), 'x', 'javascript:alert(1)')$$, 'javascript: URL rejected');
select pg_temp.expect_fail($$insert into profile_links (user_id, label, url) values (auth.uid(), 'x', 'http://insecure.example')$$, 'non-https URL rejected');
-- Upsert / ON CONFLICT on another user's row
select pg_temp.expect_fail($$insert into profile_settings (user_id, message_permission) values ('22222222-2222-2222-2222-222222222222','nobody') on conflict (user_id) do update set message_permission = 'nobody'$$, 'upsert into another user settings denied');
-- Bulk update touches only own rows
update profile_links set label = 'hacked';
reset role;
select pg_temp.check((select label from profile_links where user_id='22222222-2222-2222-2222-222222222222') = 'private', 'bulk update cannot touch other users rows');
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select pg_temp.check((select count(*) from profile_links where user_id='22222222-2222-2222-2222-222222222222') = 0, 'other user private link hidden');
-- Delete another user's records: zero rows affected
delete from profile_links where user_id = '22222222-2222-2222-2222-222222222222';
delete from user_follows where follower_id <> auth.uid();
reset role;
select pg_temp.check((select count(*) from profile_links where user_id='22222222-2222-2222-2222-222222222222') = 1, 'cannot delete other users records');
-- Embedded relationship (join) cannot expose hidden rows or private columns
select pg_temp.as_user(null);
select pg_temp.check((select count(*) from profiles p join profile_locations l on l.user_id = p.id) = 0, 'join does not expose hidden locations');
select pg_temp.expect_fail($$select p.status from user_skills s join profiles p on p.id = s.user_id$$, 'join cannot read private profile columns');
select pg_temp.expect_fail($$select count(*) from profiles where status = 'suspended'$$, 'cannot filter on private column (existence disclosure)');
reset role;
-- Admin without admins.manage cannot grant roles
insert into admin_members (user_id, role_id) select '66666666-6666-6666-6666-666666666666', id from admin_roles where name = 'moderator';
select pg_temp.as_user('66666666-6666-6666-6666-666666666666');
select pg_temp.check(public.is_admin(), 'moderator is an admin');
select pg_temp.expect_fail($$select admin_grant_role(auth.uid(), 'super_admin')$$, 'admin without admins.manage cannot escalate');
select pg_temp.expect_fail($$insert into skills (category_id, slug, name_ar, name_en) values ('aaaaaaaa-0000-0000-0000-000000000001','m-skill','م','M')$$, 'moderator lacks taxonomy permission');
reset role;

-- ===== Works, reports, storage (0007) =====
update profiles set status = 'active' where id = '44444444-4444-4444-4444-444444444444';
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
insert into works (id, owner_id, title, visibility, image_path) values
 ('a0000000-0000-0000-0000-000000000001', auth.uid(), 'عمل عام', 'public', '11111111-1111-1111-1111-111111111111/a0000000-0000-0000-0000-000000000001.webp'),
 ('a0000000-0000-0000-0000-000000000002', auth.uid(), 'عمل خاص', 'private', '11111111-1111-1111-1111-111111111111/a0000000-0000-0000-0000-000000000002.webp');
insert into work_skills values ('a0000000-0000-0000-0000-000000000001', 'bbbbbbbb-0000-0000-0000-000000000001');
select pg_temp.expect_fail($$insert into works (owner_id, title) values ('22222222-2222-2222-2222-222222222222', 'impersonation')$$, 'cannot publish as another user');
select pg_temp.expect_fail($$insert into works (owner_id, title, image_path) values (auth.uid(), 'x', '22222222-2222-2222-2222-222222222222/a0000000-0000-0000-0000-000000000009.webp')$$, 'cannot point work at another users image');
select pg_temp.expect_fail($$insert into works (owner_id, title, image_path) values (auth.uid(), 'x', '../../etc/passwd')$$, 'image path traversal rejected');
select pg_temp.expect_fail($$update works set moderation = 'removed' where id = 'a0000000-0000-0000-0000-000000000001'$$, 'owner cannot change moderation state');
insert into storage.objects (bucket_id, name) values ('works', auth.uid()::text || '/a0000000-0000-0000-0000-000000000001.webp'), ('works', auth.uid()::text || '/a0000000-0000-0000-0000-000000000002.webp');
select pg_temp.expect_fail($$insert into storage.objects (bucket_id, name) values ('works', '22222222-2222-2222-2222-222222222222/evil.webp')$$, 'cannot upload into another users folder');
reset role;
select pg_temp.as_user(null);
select pg_temp.check((select count(*) from works) = 1, 'anon sees only public works');
select pg_temp.check((select count(*) from storage.objects) = 1, 'anon can read only public work image');
select pg_temp.expect_fail($$insert into works (owner_id, title) values ('11111111-1111-1111-1111-111111111111','x')$$, 'anon cannot publish');
select pg_temp.expect_fail($$insert into reports (reporter_id, work_id, reason) values ('11111111-1111-1111-1111-111111111111','a0000000-0000-0000-0000-000000000001','spam')$$, 'anon cannot report');
reset role;
select pg_temp.as_user('77777777-7777-7777-7777-777777777777');
select pg_temp.check((select count(*) from works where visibility='private') = 0, 'other user cannot see private work');
update works set title = 'hacked' where id = 'a0000000-0000-0000-0000-000000000001';
delete from works where id = 'a0000000-0000-0000-0000-000000000001';
delete from storage.objects where name like '11111111%';
reset role;
select pg_temp.check((select title from works where id='a0000000-0000-0000-0000-000000000001') = 'عمل عام' and (select count(*) from storage.objects) = 2, 'other user cannot edit/delete work or image');
select pg_temp.as_user('77777777-7777-7777-7777-777777777777');
insert into reports (reporter_id, work_id, reason, details) values (auth.uid(), 'a0000000-0000-0000-0000-000000000001', 'spam', 'test');
select pg_temp.expect_fail($$insert into reports (reporter_id, work_id, reason) values (auth.uid(), 'a0000000-0000-0000-0000-000000000001', 'spam')$$, 'duplicate open report prevented');
select pg_temp.expect_fail($$insert into reports (reporter_id, profile_id, reason) values ('11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222', 'spam')$$, 'cannot report as someone else');
update reports set status = 'dismissed';
select pg_temp.check((select status::text from reports limit 1) = 'open', 'reporter cannot change report status (0 rows affected)');
select pg_temp.check((select count(*) from reports) = 1, 'reporter sees own report');
reset role;
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select pg_temp.check((select count(*) from reports) = 0, 'reported user cannot see who reported them');
reset role;
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
select pg_temp.check((select count(*) from reports) = 1, 'moderator sees report queue');
update works set moderation = 'removed' where id = 'a0000000-0000-0000-0000-000000000001';
reset role;
select pg_temp.as_user(null);
select pg_temp.check((select count(*) from works) = 0 and (select count(*) from storage.objects) = 0, 'removed work and its image hidden from public');
reset role;
-- blocking hides works too
update works set moderation = 'active' where id = 'a0000000-0000-0000-0000-000000000001';
insert into blocks values ('11111111-1111-1111-1111-111111111111', '77777777-7777-7777-7777-777777777777');
select pg_temp.as_user('77777777-7777-7777-7777-777777777777');
select pg_temp.check((select count(*) from works) = 0, 'blocked user cannot see blockers works');
reset role;



-- ===== Messaging, avatars, follows (0009) =====
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select start_conversation('55555555-5555-5555-5555-555555555555') as conv \gset
select pg_temp.check((select start_conversation('55555555-5555-5555-5555-555555555555')) = :'conv'::uuid, 'existing conversation reused (no duplicates)');
insert into messages (conversation_id, sender_id, body, client_id) values (:'conv', auth.uid(), 'مرحبا <script>x</script>', 'c0000000-0000-0000-0000-000000000001');
select pg_temp.expect_fail($$insert into messages (conversation_id, sender_id, body, client_id) values ((select id from conversations limit 1), auth.uid(), 'dup', 'c0000000-0000-0000-0000-000000000001')$$, 'retry with same client_id cannot duplicate');
select pg_temp.expect_fail($$insert into messages (conversation_id, sender_id, body, client_id) values ((select id from conversations limit 1), '55555555-5555-5555-5555-555555555555', 'spoof', gen_random_uuid())$$, 'cannot send as another user');
select pg_temp.expect_fail($$insert into messages (conversation_id, sender_id, body, client_id) values ((select id from conversations limit 1), auth.uid(), '   ', gen_random_uuid())$$, 'empty message rejected');
select pg_temp.expect_fail($$select start_conversation('22222222-2222-2222-2222-222222222222')$$, 'cannot message a user who blocked you');
select pg_temp.expect_fail($$update profiles set avatar_key = '22222222-2222-2222-2222-222222222222/avatar-1700000000000.webp' where id = auth.uid()$$, 'avatar must live in own folder');
update profiles set avatar_key = '11111111-1111-1111-1111-111111111111/avatar-1700000000000.webp' where id = auth.uid();
select pg_temp.expect_fail($$insert into storage.objects (bucket_id, name) values ('avatars', '55555555-5555-5555-5555-555555555555/avatar-1.webp')$$, 'cannot upload avatar into another users folder');
reset role;
select pg_temp.as_user('55555555-5555-5555-5555-555555555555');
select pg_temp.check((select count(*) from messages) = 1, 'recipient reads the message');
select pg_temp.check((select unread from my_conversations() limit 1) = 1 and unread_message_count() = 1, 'unread count correct');
select mark_conversation_read(:'conv');
select pg_temp.check(unread_message_count() = 0, 'mark as read clears unread');
insert into messages (conversation_id, sender_id, body, client_id) values (:'conv', auth.uid(), 'أهلًا Noura', gen_random_uuid());
update profile_settings set message_permission = 'nobody' where user_id = auth.uid();
reset role;
select pg_temp.as_user('66666666-6666-6666-6666-666666666666');
select pg_temp.check((select count(*) from messages) = 0 and (select count(*) from conversations) = 0, 'non-participant cannot read conversations or messages');
select pg_temp.expect_fail($$insert into messages (conversation_id, sender_id, body, client_id) values ((select id from conversations limit 1), auth.uid(), 'intrude', gen_random_uuid())$$, 'non-participant cannot post');
select pg_temp.expect_fail($$select start_conversation('55555555-5555-5555-5555-555555555555')$$, 'recipient setting "nobody" enforced server-side');
reset role;
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
insert into messages (conversation_id, sender_id, body, client_id) values (:'conv', auth.uid(), 'reply allowed in existing thread', gen_random_uuid());
select pg_temp.check((select followers from profile_stats('11111111-1111-1111-1111-111111111111')) >= 0, 'profile stats available');
reset role;
insert into blocks values ('55555555-5555-5555-5555-555555555555', '11111111-1111-1111-1111-111111111111');
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select pg_temp.expect_fail($$insert into messages (conversation_id, sender_id, body, client_id) values ((select id from conversations limit 1), auth.uid(), 'after block', gen_random_uuid())$$, 'blocking stops messaging');
select pg_temp.check(not (select can_message from profile_stats('55555555-5555-5555-5555-555555555555') union all select false limit 1), 'blocked profile not messageable');
reset role;
delete from blocks where blocker_id = '55555555-5555-5555-5555-555555555555';
select pg_temp.as_user(null);
select pg_temp.expect_fail($$select count(*) from messages$$, 'anon cannot read messages');
select pg_temp.expect_fail($$select * from my_conversations()$$, 'anon cannot list conversations');
reset role;
select pg_temp.check(exists (select 1 from pg_publication_tables where pubname='supabase_realtime' and tablename='messages'), 'messages published for realtime');


-- ===== Search (0009) =====
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select pg_temp.check((select count(*) from search_people('Google')) = 1, 'search finds people by display name');
select pg_temp.check((select count(*) from search_people('noura')) = 1, 'search finds people by username');
select pg_temp.check((select count(*) from search_people('khalid')) = 0, 'search hides users who blocked you');
select pg_temp.check((select count(*) from search_people('%')) >= 0 and (select count(*) from search_people('''); drop table profiles; --')) = 0, 'search input is treated as data');
select pg_temp.check(public.normalize_search('أحمد إيمان آمنة سلمى') = public.normalize_search('احمد ايمان امنه سلمي'), 'Arabic normalisation (alef/ta marbuta/alef maqsura)');
select pg_temp.check((select count(*) from search_works('عمل')) >= 1 and not exists (select 1 from search_works('خاص')), 'work search returns public works only');
insert into user_follows values (auth.uid(), '55555555-5555-5555-5555-555555555555') on conflict do nothing;
select pg_temp.check((select is_following from profile_stats('55555555-5555-5555-5555-555555555555')), 'follow persists and is reflected in stats');
delete from user_follows where follower_id = auth.uid() and followee_id = '55555555-5555-5555-5555-555555555555';
select pg_temp.check(not (select is_following from profile_stats('55555555-5555-5555-5555-555555555555')), 'unfollow persists');
reset role;


-- ===== Username protection (0010) =====
insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values ('88888888-8888-8888-8888-888888888888', 'bot@test.local', '{"age_confirmed":true,"terms_version":"2026-12-08","username":"prettyname"}', null);
select pg_temp.check((select username::text from profiles where id='88888888-8888-8888-8888-888888888888') like 'user\_%', 'unconfirmed email does not reserve the requested username');
select pg_temp.check((select count(*) from profiles where username='prettyname') = 0, 'requested name stays free while unconfirmed');
update auth.users set email_confirmed_at = now() where id = '88888888-8888-8888-8888-888888888888';
select pg_temp.check((select username::text from profiles where id='88888888-8888-8888-8888-888888888888') = 'prettyname', 'username applied after email confirmation');
insert into auth.users (id, email, raw_user_meta_data) values ('99999999-9999-9999-9999-999999999999', 'r@test.local', '{"age_confirmed":true,"terms_version":"2026-12-08","username":"admin"}');
select pg_temp.check((select username::text from profiles where id='99999999-9999-9999-9999-999999999999') like 'user\_%', 'reserved username refused at signup');
select pg_temp.as_user('99999999-9999-9999-9999-999999999999');
select pg_temp.expect_fail($$update profiles set username = 'wahaj_team' where id = auth.uid()$$, 'reserved username refused on change');
update profiles set username = 'first_name' where id = auth.uid();
select pg_temp.expect_fail($$update profiles set username = 'second_name' where id = auth.uid()$$, 'username change limited to once per 7 days');
select pg_temp.check((select count(*) from search_people('@first_name')) = 1, 'search by @username works');
reset role;


-- ===== Moderation actions (0011) =====
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select pg_temp.expect_fail($$select admin_moderate('suspend', null, '55555555-5555-5555-5555-555555555555')$$, 'ordinary user cannot suspend accounts');
select pg_temp.expect_fail($$select admin_moderate('remove_work', null, null, 'a0000000-0000-0000-0000-000000000001')$$, 'ordinary user cannot remove works');
reset role;
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
select admin_moderate('suspend', null, '55555555-5555-5555-5555-555555555555', null, 'test');
reset role;
select pg_temp.check((select status::text from profiles where id='55555555-5555-5555-5555-555555555555') = 'suspended', 'admin can suspend');
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
select admin_moderate('restore', null, '55555555-5555-5555-5555-555555555555', null, 'test');
select pg_temp.check((select count(*) from moderation_log) = 2, 'moderation actions are logged');
select pg_temp.expect_fail($$delete from moderation_log$$, 'moderation log cannot be deleted');
reset role;
select pg_temp.expect_fail($$update moderation_log set reason = 'x'$$, 'moderation log is append-only even for owner');


-- ===== Notifications (0012) =====
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
insert into user_follows values (auth.uid(), '55555555-5555-5555-5555-555555555555');
select pg_temp.expect_fail($$insert into notifications (user_id, actor_id, kind) values ('55555555-5555-5555-5555-555555555555', auth.uid(), 'follow')$$, 'users cannot forge notifications');
select pg_temp.check((select count(*) from notifications) = 0, 'actor cannot read the recipient notifications');
reset role;
select pg_temp.as_user('55555555-5555-5555-5555-555555555555');
select pg_temp.check(unread_notification_count() = 1, 'follow creates a notification');
select pg_temp.check((select actor_username from my_notifications()) is not null, 'my_notifications lists the follower');
select mark_notifications_read();
select pg_temp.check(unread_notification_count() = 0, 'mark read clears unread count');
select pg_temp.expect_fail($$update notifications set kind = 'follow', user_id = '11111111-1111-1111-1111-111111111111'$$, 'cannot reassign notifications');
reset role;
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
delete from user_follows where followee_id = '55555555-5555-5555-5555-555555555555';
reset role;
select pg_temp.check((select count(*) from notifications where user_id = '55555555-5555-5555-5555-555555555555') = 0, 'unfollow removes the notification');


-- ===== Work interactions (0013) =====
reset role;
insert into auth.users (id, email, raw_user_meta_data) values ('d1000000-0000-0000-0000-000000000001', 'i1@test.local', '{"age_confirmed":true,"terms_version":"2026-12-08","username":"owner_i"}'), ('d2000000-0000-0000-0000-000000000002', 'i2@test.local', '{"age_confirmed":true,"terms_version":"2026-12-08","username":"fan_i"}'), ('d3000000-0000-0000-0000-000000000003', 'i3@test.local', '{"age_confirmed":true,"terms_version":"2026-12-08","username":"other_i"}');
insert into works (id, owner_id, title, visibility) values ('b0000000-0000-0000-0000-000000000001', 'd1000000-0000-0000-0000-000000000001', 'public work', 'public'), ('b0000000-0000-0000-0000-000000000002', 'd1000000-0000-0000-0000-000000000001', 'private work', 'private');
select pg_temp.as_user('d2000000-0000-0000-0000-000000000002');
insert into work_likes (work_id, user_id) values ('b0000000-0000-0000-0000-000000000001', auth.uid());
select pg_temp.expect_fail($$insert into work_likes (work_id, user_id) values ('b0000000-0000-0000-0000-000000000002', auth.uid())$$, 'cannot like a private work');
select pg_temp.expect_fail($$insert into work_likes (work_id, user_id) values ('b0000000-0000-0000-0000-000000000001', 'd3000000-0000-0000-0000-000000000003')$$, 'cannot like as someone else');
insert into work_comments (work_id, body) values ('b0000000-0000-0000-0000-000000000001', 'great work');
select pg_temp.expect_fail($$insert into work_comments (work_id, body) values ('b0000000-0000-0000-0000-000000000002', 'x')$$, 'cannot comment on a private work');
select pg_temp.expect_fail($$update work_comments set body = 'edited'$$, 'comments cannot be edited by users');
insert into bookmarks (user_id, work_id) values (auth.uid(), 'b0000000-0000-0000-0000-000000000001');
insert into boards (id, owner_id, name) values ('c0000000-0000-0000-0000-000000000001', auth.uid(), 'Inspiration');
insert into board_items (board_id, work_id) values ('c0000000-0000-0000-0000-000000000001', 'b0000000-0000-0000-0000-000000000001');
select pg_temp.check((select likes from work_stats('b0000000-0000-0000-0000-000000000001')) = 1 and (select saved from work_stats('b0000000-0000-0000-0000-000000000001')), 'work_stats counts like and bookmark');
select pg_temp.check((select count(*) from work_comments_list('b0000000-0000-0000-0000-000000000001')) = 1, 'comment listed');
reset role;
select pg_temp.as_user('d3000000-0000-0000-0000-000000000003');
select pg_temp.check((select count(*) from bookmarks) = 0, 'bookmarks are private');
select pg_temp.check((select count(*) from boards) = 0, 'private boards hidden from others');
select pg_temp.expect_fail($$insert into board_items (board_id, work_id) values ('c0000000-0000-0000-0000-000000000001', 'b0000000-0000-0000-0000-000000000001')$$, 'cannot add to another user board');
select pg_temp.check((select count(*) from work_likes) = 0, 'likes of others not listable');
reset role;
select pg_temp.as_user('d1000000-0000-0000-0000-000000000001');
select pg_temp.check((select count(*) from my_notifications() where kind in ('like', 'comment')) = 2, 'owner notified of like and comment');
select pg_temp.check((select count(*) from work_comments_list('b0000000-0000-0000-0000-000000000001') where can_delete) = 1, 'work owner can delete comments on own work');
delete from work_comments where work_id = 'b0000000-0000-0000-0000-000000000001';
select pg_temp.check((select comments from work_stats('b0000000-0000-0000-0000-000000000001')) = 0, 'owner deleted the comment');
reset role;
select pg_temp.as_user('d2000000-0000-0000-0000-000000000002');
delete from work_likes where work_id = 'b0000000-0000-0000-0000-000000000001';
reset role;
select pg_temp.check((select count(*) from notifications where kind = 'like') = 0, 'unlike removes like notification');
select pg_temp.check((select count(*) from notifications where kind = 'comment') = 0, 'deleted comment removes its notification');


-- ===== Skill verification + suggestions (0014) =====
reset role;
insert into user_skills (id, user_id, skill_id, level) values ('e0000000-0000-0000-0000-000000000001', 'd2000000-0000-0000-0000-000000000002', 'bbbbbbbb-0000-0000-0000-000000000001', 'advanced');
insert into works (id, owner_id, title) values ('b0000000-0000-0000-0000-000000000003', 'd2000000-0000-0000-0000-000000000002', 'evidence work');
select pg_temp.as_user('d2000000-0000-0000-0000-000000000002');
insert into skill_verification_requests (id, user_skill_id, work_id, description, original_date) values ('f0000000-0000-0000-0000-000000000001', 'e0000000-0000-0000-0000-000000000001', 'b0000000-0000-0000-0000-000000000003', 'Portrait series shot in 2025 with my own camera.', '2025-05-01');
select pg_temp.check((select verification_status::text from user_skills where id = 'e0000000-0000-0000-0000-000000000001') = 'pending_review', 'request sets skill to pending_review');
select pg_temp.expect_fail($$insert into skill_verification_requests (user_skill_id, description) values ('e0000000-0000-0000-0000-000000000001', 'second open request here')$$, 'only one open request per skill');
select pg_temp.expect_fail($$update skill_verification_requests set status = 'verified'$$, 'applicant cannot verify own request');
select pg_temp.expect_fail($$select admin_decide_verification('f0000000-0000-0000-0000-000000000001', 'verified')$$, 'non-admin cannot decide verification');
insert into skill_suggestions (user_id, name, category_id) values (auth.uid(), 'Drone photography', 'aaaaaaaa-0000-0000-0000-000000000001');
reset role;
select pg_temp.as_user('d3000000-0000-0000-0000-000000000003');
select pg_temp.expect_fail($$insert into skill_verification_requests (user_skill_id, description) values ('e0000000-0000-0000-0000-000000000001', 'not my skill at all here')$$, 'cannot request verification for another user skill');
select pg_temp.check((select count(*) from skill_verification_requests) = 0, 'requests are private to applicant');
reset role;
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
select pg_temp.expect_fail($$select admin_decide_verification('f0000000-0000-0000-0000-000000000001', 'rejected')$$, 'rejection requires a reason');
select admin_decide_verification('f0000000-0000-0000-0000-000000000001', 'verified', 'Original work confirmed');
select pg_temp.check((select verification_status::text from user_skills where id = 'e0000000-0000-0000-0000-000000000001') = 'verified', 'admin verifies skill');
select pg_temp.expect_fail($$select admin_decide_verification('f0000000-0000-0000-0000-000000000001', 'rejected', 'x')$$, 'decided request cannot be changed');
select pg_temp.check(admin_decide_suggestion((select id from skill_suggestions where name = 'Drone photography'), 'accepted', null, 'تصوير بالدرون', 'Drone photography') is not null, 'accepting suggestion creates skill');
select pg_temp.check(exists (select 1 from skills where name_en = 'Drone photography'), 'new skill exists');
reset role;
select pg_temp.as_user('d2000000-0000-0000-0000-000000000002');
select pg_temp.check((select count(*) from my_notifications() where kind in ('verification', 'suggestion')) = 2, 'applicant notified of verification and suggestion outcomes');
reset role;


-- ===== Companies, opportunities, applications (0015) =====
reset role;
insert into auth.users (id, email, raw_user_meta_data) values ('c1000000-0000-0000-0000-000000000001', 'co@test.local', '{"age_confirmed":true,"terms_version":"2026-12-08","username":"co_one","account_type":"company"}');
update profiles set account_type = 'company' where id = 'c1000000-0000-0000-0000-000000000001';
select pg_temp.as_user('d2000000-0000-0000-0000-000000000002');
select pg_temp.expect_fail($$insert into company_profiles (profile_id, legal_name) values (auth.uid(), 'Fake Co')$$, 'individuals cannot create company profiles');
select pg_temp.expect_fail($$insert into opportunities (title, description, type) values ('Designer', 'We need a designer for a long project here.', 'freelance')$$, 'individuals cannot create opportunities');
reset role;
select pg_temp.as_user('c1000000-0000-0000-0000-000000000001');
insert into company_profiles (profile_id, legal_name, website, description) values (auth.uid(), 'Co One LLC', 'https://co.example.com', 'We build things.');
select pg_temp.expect_fail($$update company_profiles set verification_status = 'verified'$$, 'company cannot self-verify');
insert into opportunities (id, title, description, type) values ('a1000000-0000-0000-0000-000000000001', 'Photographer', 'Event photographer needed for a three-day conference.', 'freelance');
select pg_temp.expect_fail($$update opportunities set status = 'published' where id = 'a1000000-0000-0000-0000-000000000001'$$, 'unverified company cannot publish');
insert into company_verification_requests (id, registration_number, contact_name, contact_email) values ('a2000000-0000-0000-0000-000000000001', 'CR-1010', 'Sara', 'sara@co.example.com');
select pg_temp.check((select verification_status::text from company_profiles where profile_id = auth.uid()) = 'pending', 'request sets company pending');
reset role;
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
select admin_decide_company('a2000000-0000-0000-0000-000000000001', 'verified', 'CR checked');
reset role;
select pg_temp.as_user('c1000000-0000-0000-0000-000000000001');
update opportunities set status = 'published' where id = 'a1000000-0000-0000-0000-000000000001';
select pg_temp.check((select status::text from opportunities where id = 'a1000000-0000-0000-0000-000000000001') = 'published', 'verified company publishes');
reset role;
select pg_temp.as_user('d2000000-0000-0000-0000-000000000002');
select pg_temp.check((select count(*) from opportunities where id = 'a1000000-0000-0000-0000-000000000001') = 1, 'published opportunity visible');
insert into applications (id, opportunity_id, cover_note) values ('a3000000-0000-0000-0000-000000000001', 'a1000000-0000-0000-0000-000000000001', 'I have shot five conferences before.');
select pg_temp.expect_fail($$insert into applications (opportunity_id, cover_note) values ('a1000000-0000-0000-0000-000000000001', 'Applying a second time here.')$$, 'duplicate application rejected');
select pg_temp.expect_fail($$update applications set status = 'accepted'$$, 'applicant cannot accept own application');
reset role;
select pg_temp.as_user('d3000000-0000-0000-0000-000000000003');
select pg_temp.check((select count(*) from applications) = 0, 'other users cannot see applications');
select pg_temp.expect_fail($$select admin_decide_company('a2000000-0000-0000-0000-000000000001', 'rejected', 'x')$$, 'non-admin cannot decide company verification');
reset role;
select pg_temp.as_user('c1000000-0000-0000-0000-000000000001');
select pg_temp.check((select count(*) from applications) = 1, 'company sees applications to its opportunities');
update applications set status = 'shortlisted' where id = 'a3000000-0000-0000-0000-000000000001';
select pg_temp.expect_fail($$update applications set cover_note = 'changed by company here'$$, 'company cannot edit applicant content');
select pg_temp.check((select count(*) from my_notifications() where kind = 'application') = 1, 'company notified of new application');
reset role;
select pg_temp.as_user('d2000000-0000-0000-0000-000000000002');
select pg_temp.check((select detail from my_notifications() where kind = 'application_status') = 'shortlisted', 'applicant notified of status change');
update applications set status = 'withdrawn' where id = 'a3000000-0000-0000-0000-000000000001';
reset role;


-- ===== Admin portal (0016) =====
select pg_temp.as_user('d2000000-0000-0000-0000-000000000002');
select pg_temp.check((select count(*) from admin_search_users('')) = 0, 'non-admin user search returns nothing');
select pg_temp.expect_fail($$select admin_set_role('d2000000-0000-0000-0000-000000000002', 'super_admin')$$, 'user cannot grant self admin');
select pg_temp.check((select count(*) from admin_audit_log()) = 0, 'non-admin cannot read audit log');
reset role;
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
select pg_temp.check((select count(*) from admin_search_users('fan_i')) = 1, 'admin finds user by username');
select pg_temp.expect_fail($$select admin_set_role('44444444-4444-4444-4444-444444444444', null)$$, 'admin cannot change own roles');
select admin_set_role('d3000000-0000-0000-0000-000000000003', 'moderator');
select pg_temp.check((select count(*) from admin_audit_log() where action = 'grant_role') = 1, 'role grant audited');
reset role;
select pg_temp.as_user('d3000000-0000-0000-0000-000000000003');
select pg_temp.check(has_admin_permission('moderation.manage') and not has_admin_permission('admins.manage'), 'moderator role gets least privilege');
select pg_temp.expect_fail($$select admin_set_role('d2000000-0000-0000-0000-000000000002', 'super_admin')$$, 'moderator cannot escalate others');
reset role;
update profiles set status = 'suspended' where id = 'd3000000-0000-0000-0000-000000000003';
select pg_temp.as_user('d3000000-0000-0000-0000-000000000003');
select pg_temp.check(not has_admin_permission('moderation.manage'), 'suspended admin loses access');
reset role;
update profiles set status = 'active' where id = 'd3000000-0000-0000-0000-000000000003';


-- ===== Drafts (0017) =====
reset role;
insert into works (id, owner_id, title, status) values ('b0000000-0000-0000-0000-000000000009', 'd1000000-0000-0000-0000-000000000001', 'my draft', 'draft');
select pg_temp.as_user('d2000000-0000-0000-0000-000000000002');
select pg_temp.check((select count(*) from works where id = 'b0000000-0000-0000-0000-000000000009') = 0, 'drafts hidden from others');
reset role;
select pg_temp.as_user('d1000000-0000-0000-0000-000000000001');
select pg_temp.check((select count(*) from works where id = 'b0000000-0000-0000-0000-000000000009') = 1, 'owner sees own draft');
update works set status = 'published' where id = 'b0000000-0000-0000-0000-000000000009';
reset role;
select pg_temp.as_user('d2000000-0000-0000-0000-000000000002');
select pg_temp.check((select count(*) from works where id = 'b0000000-0000-0000-0000-000000000009') = 1, 'published draft becomes visible');
reset role;


-- ===== Media kinds, cover, talent discovery (0018) =====
select pg_temp.as_user('d2000000-0000-0000-0000-000000000002');
insert into works (owner_id, title, kind, description) values (auth.uid(), 'Short story', 'text', 'Once upon a time in the old souq of Riyadh...');
insert into works (owner_id, title, kind, link_url) values (auth.uid(), 'My film', 'link', 'https://youtube.com/watch?v=abc');
select pg_temp.expect_fail($$insert into works (owner_id, title, kind, link_url) values (auth.uid(), 'Bad link', 'link', 'javascript:alert(1)')$$, 'link works require https');
select pg_temp.expect_fail($$insert into works (owner_id, title, kind) values (auth.uid(), 'Empty text', 'text')$$, 'text works need content');
select pg_temp.expect_fail($$update profiles set cover_key = 'd1000000-0000-0000-0000-000000000001/cover-d1000000-0000-0000-0000-000000000001.webp' where id = auth.uid()$$, 'cover must be in own folder');
select pg_temp.expect_fail($$insert into saved_candidates (company_id, candidate_id) values (auth.uid(), 'd3000000-0000-0000-0000-000000000003')$$, 'individuals cannot save candidates');
reset role;
select pg_temp.as_user('c1000000-0000-0000-0000-000000000001');
select pg_temp.check((select count(*) from search_talent(null, 'fan_i')) = 1 and (select verified from search_talent(null, 'fan_i')), 'company finds talent with verified skill');
insert into saved_candidates (company_id, candidate_id) values (auth.uid(), 'd2000000-0000-0000-0000-000000000002');
select pg_temp.check((select count(*) from saved_candidates) = 1, 'company saved candidate');
reset role;
select pg_temp.as_user('d3000000-0000-0000-0000-000000000003');
select pg_temp.check((select count(*) from saved_candidates) = 0, 'saved candidates private to company');
reset role;


-- ===== Reviews & recommendations (0019) =====
select pg_temp.as_user('d3000000-0000-0000-0000-000000000003');
select pg_temp.expect_fail($$insert into feedback_requests (kind, subject_id) values ('recommendation', 'd2000000-0000-0000-0000-000000000002')$$, 'no prior dealings → cannot request');
reset role;
select pg_temp.as_user('c1000000-0000-0000-0000-000000000001');
insert into feedback_requests (id, kind, subject_id, message) values ('f1000000-0000-0000-0000-000000000001', 'review', 'd2000000-0000-0000-0000-000000000002', 'You applied to our photographer role.');
select pg_temp.expect_fail($$insert into feedback (request_id, body, rating) values ('f1000000-0000-0000-0000-000000000001', 'Great photographer, very professional work.', 5)$$, 'cannot write before talent accepts');
select pg_temp.expect_fail($$update feedback_requests set status = 'accepted' where id = 'f1000000-0000-0000-0000-000000000001'$$, 'author cannot accept own request');
reset role;
select pg_temp.as_user('d2000000-0000-0000-0000-000000000002');
update feedback_requests set status = 'accepted' where id = 'f1000000-0000-0000-0000-000000000001';
reset role;
select pg_temp.as_user('c1000000-0000-0000-0000-000000000001');
insert into feedback (request_id, body, rating) values ('f1000000-0000-0000-0000-000000000001', 'Great photographer, very professional work.', 5);
select pg_temp.expect_fail($$insert into feedback (request_id, body, rating) values ('f1000000-0000-0000-0000-000000000001', 'Second review for the same request here.', 4)$$, 'only one review per accepted request');
select pg_temp.expect_fail($$update feedback set body = 'edited body text here for test'$$, 'author cannot edit after posting');
reset role;
select pg_temp.as_user('d3000000-0000-0000-0000-000000000003');
select pg_temp.check((select count(*) from profile_feedback('d2000000-0000-0000-0000-000000000002')) = 1, 'review visible on profile');
reset role;
select pg_temp.as_user('d2000000-0000-0000-0000-000000000002');
update feedback set hidden_by_subject = true;
select pg_temp.check((select count(*) from my_notifications() where kind in ('feedback_request', 'feedback_posted')) = 2, 'talent notified of request and posted review');
reset role;
select pg_temp.as_user('d3000000-0000-0000-0000-000000000003');
select pg_temp.check((select count(*) from profile_feedback('d2000000-0000-0000-0000-000000000002')) = 0, 'talent can hide a review from profile');
reset role;


-- ===== Notification preferences + templates (0020) =====
select pg_temp.as_user('d1000000-0000-0000-0000-000000000001');
update profile_settings set notify_likes = false where user_id = auth.uid();
update profiles set profile_template = 'minimal' where id = auth.uid();
select pg_temp.expect_fail($$update profiles set profile_template = 'hacked' where id = auth.uid()$$, 'template must be a known value');
reset role;
select pg_temp.as_user('d2000000-0000-0000-0000-000000000002');
insert into work_likes (work_id, user_id) values ('b0000000-0000-0000-0000-000000000001', auth.uid());
reset role;
select pg_temp.check((select count(*) from notifications where user_id = 'd1000000-0000-0000-0000-000000000001' and kind = 'like') = 0, 'opted-out like notifications suppressed');
select pg_temp.check((select profile_template from profiles where id = 'd1000000-0000-0000-0000-000000000001') = 'minimal', 'template saved');


-- ===== Security hardening (0021) =====
select pg_temp.as_user(null);
select pg_temp.expect_fail($$select can_message('d1000000-0000-0000-0000-000000000001', 'd2000000-0000-0000-0000-000000000002')$$, 'anon cannot probe can_message between third parties');
reset role;
select pg_temp.as_user('d3000000-0000-0000-0000-000000000003');
select pg_temp.check(not can_message('d1000000-0000-0000-0000-000000000001', 'd2000000-0000-0000-0000-000000000002'), 'user cannot evaluate can_message for other senders');
do $$ begin for i in 1..20 loop insert into profile_links (user_id, label, url, position) values (auth.uid(), 'l' || i, 'https://example.com/' || i, i); end loop; end $$;
select pg_temp.expect_fail($$insert into profile_links (user_id, label, url, position) values (auth.uid(), 'l21', 'https://example.com/21', 21)$$, 'profile links capped at 20');
do $$ begin for i in 1..10 loop insert into skill_suggestions (user_id, name) values (auth.uid(), 'suggestion ' || i); end loop; end $$;
select pg_temp.expect_fail($$insert into skill_suggestions (user_id, name) values (auth.uid(), 'suggestion 11')$$, 'skill suggestions limited per day');
reset role;


-- ===== Admin MFA (0022) =====
select set_config('request.jwt.claims', json_build_object('sub', '44444444-4444-4444-4444-444444444444', 'iat', extract(epoch from now())::bigint, 'aal', 'aal1')::text, false);
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
select pg_temp.check(not has_admin_permission('moderation.manage'), 'admin without MFA (aal1) has no admin permissions');
select pg_temp.check(admin_membership_pending_mfa(), 'UI can detect admin awaiting MFA');
select pg_temp.expect_fail($$select admin_moderate('suspend', null, 'd3000000-0000-0000-0000-000000000003')$$, 'aal1 admin cannot moderate');
reset role;
select set_config('request.jwt.claims', '', false);
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
select pg_temp.check(has_admin_permission('moderation.manage') and not admin_membership_pending_mfa(), 'admin with MFA (aal2) keeps permissions');
reset role;


-- ===== Reposts + rich media (0022) =====
select pg_temp.as_user('d2000000-0000-0000-0000-000000000002');
insert into work_reposts (work_id, user_id) values ('b0000000-0000-0000-0000-000000000001', auth.uid());
select pg_temp.expect_fail($$insert into work_reposts (work_id, user_id) values ('b0000000-0000-0000-0000-000000000002', auth.uid())$$, 'cannot repost a private work');
select pg_temp.expect_fail($$insert into work_reposts (work_id, user_id) values ('b0000000-0000-0000-0000-000000000003', auth.uid())$$, 'cannot repost own work');
select pg_temp.check((select reposts from work_stats('b0000000-0000-0000-0000-000000000001')) = 1, 'repost counted');
insert into works (owner_id, title, kind, media_path) values (auth.uid(), 'My track', 'audio', 'd2000000-0000-0000-0000-000000000002/d2000000-0000-0000-0000-00000000000a.mp3');
select pg_temp.expect_fail($$insert into works (owner_id, title, kind, media_path) values (auth.uid(), 'Bad', 'video', 'd2000000-0000-0000-0000-000000000002/d2000000-0000-0000-0000-00000000000b.exe')$$, 'media must be an allowed type');
select pg_temp.expect_fail($$insert into works (owner_id, title, kind, media_path) values (auth.uid(), 'Other folder', 'document', 'd1000000-0000-0000-0000-000000000001/d1000000-0000-0000-0000-00000000000c.pdf')$$, 'media must be in own folder');
reset role;
select pg_temp.check((select count(*) from notifications where user_id = 'd1000000-0000-0000-0000-000000000001' and kind = 'repost') = 1, 'owner notified of repost');


-- ===== Admin stats, security events, categories (0022) =====
select pg_temp.as_user('d2000000-0000-0000-0000-000000000002');
select pg_temp.check(admin_platform_stats() is null and admin_security_events() is null, 'non-admin gets no platform stats or security events');
select pg_temp.expect_fail($$insert into categories (slug, name_ar, name_en) values ('hack', 'x', 'x')$$, 'non-admin cannot create categories');
reset role;
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
select pg_temp.check((admin_platform_stats() ->> 'users')::int > 0, 'admin sees live platform stats');
select pg_temp.check(admin_security_events() ? 'failed_logins_24h', 'admin sees security events');
insert into categories (slug, name_ar, name_en) values ('drone-art', 'فن الدرون', 'Drone art');
update categories set is_active = false where slug = 'drone-art';
reset role;
select pg_temp.as_user('d2000000-0000-0000-0000-000000000002');
select pg_temp.check((select count(*) from categories where slug = 'drone-art') = 0, 'inactive category hidden from users');
reset role;


-- ===== Image renditions (0023) =====
select pg_temp.as_user('d2000000-0000-0000-0000-000000000002');
insert into works (owner_id, title, image_path, thumb_path, image_w, image_h, image_color) values (auth.uid(), 'Rendition', 'd2000000-0000-0000-0000-000000000002/d2000000-0000-0000-0000-0000000000e1.webp', 'd2000000-0000-0000-0000-000000000002/d2000000-0000-0000-0000-0000000000e1_t.webp', 2560, 1707, '#a07850');
select pg_temp.expect_fail($$insert into works (owner_id, title, image_path, thumb_path) values (auth.uid(), 'Bad thumb', 'd2000000-0000-0000-0000-000000000002/d2000000-0000-0000-0000-0000000000e2.webp', 'd1000000-0000-0000-0000-000000000001/d1000000-0000-0000-0000-0000000000e2_t.webp')$$, 'thumbnail must be in own folder');
select pg_temp.expect_fail($$insert into works (owner_id, title, image_color) values (auth.uid(), 'Bad colour', 'red; x')$$, 'placeholder colour must be a hex value');
reset role;

-- ===== Talent type (0024) =====
insert into categories (id, slug, name_ar, name_en, is_active) values ('aaaaaaaa-0000-0000-0000-0000000000f0', 'retired-cat', 'قديم', 'Old', false) on conflict do nothing;
select pg_temp.as_user('d2000000-0000-0000-0000-000000000002');
update profiles set talent_category_id = 'aaaaaaaa-0000-0000-0000-000000000001' where id = auth.uid();
select pg_temp.check((select talent_category_id from profiles where id = auth.uid()) = 'aaaaaaaa-0000-0000-0000-000000000001', 'owner sets their talent type');
select pg_temp.expect_fail($$update profiles set talent_category_id = 'aaaaaaaa-0000-0000-0000-0000000000f0' where id = auth.uid()$$, 'inactive category cannot be chosen as talent type');
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
update profiles set talent_category_id = 'aaaaaaaa-0000-0000-0000-000000000001' where id = 'd2000000-0000-0000-0000-000000000002';
reset role;
select pg_temp.check((select talent_category_id from profiles where id = 'd2000000-0000-0000-0000-000000000002') = 'aaaaaaaa-0000-0000-0000-000000000001', 'talent type set by owner only (others cannot change it)');
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select pg_temp.check((select count(*) from search_people('', 30, 'aaaaaaaa-0000-0000-0000-000000000001')) >= 1, 'search lists people by talent type alone');
select pg_temp.check((select count(*) from search_people('', 30)) = 0, 'empty search without talent type returns nothing');
reset role;
select pg_temp.as_user(null);
select pg_temp.check((select count(*) from search_people('', 30, 'aaaaaaaa-0000-0000-0000-000000000001')) >= 0, 'anon can browse by talent type');
reset role;

-- ===== Admin completion (0025) =====
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select pg_temp.expect_fail($$select * from admin_list_works()$$, 'non-admin cannot list all works');
select pg_temp.expect_fail($$select * from admin_list_opportunities()$$, 'non-admin cannot list all opportunities');
select pg_temp.expect_fail($$select * from admin_timeseries(30)$$, 'non-admin cannot read time series');
select pg_temp.expect_fail($$select admin_set_setting('maintenance', '{"on": true}')$$, 'non-admin cannot change platform settings');
select pg_temp.expect_fail($$update platform_settings set value = '{"on": true}' where key = 'maintenance'$$, 'no direct writes to platform settings');
select pg_temp.check((select value->>'on' from platform_settings where key = 'maintenance') = 'false', 'everyone can read platform settings');
select pg_temp.as_user('66666666-6666-6666-6666-666666666666');
select pg_temp.check((select count(*) from admin_list_works('', 'all', 200)) >= 1, 'moderator lists all works');
select pg_temp.check((select count(*) from admin_list_works('', 'removed', 200)) >= 0, 'moderator filters removed works');
select pg_temp.expect_fail($$select * from admin_list_works('', 'hack', 10)$$, 'unknown work filter is rejected');
select pg_temp.check((select count(*) from admin_list_opportunities('', 'all', 200)) >= 0, 'moderator lists opportunities');
select pg_temp.check((select count(*) from admin_timeseries(30)) = 30, 'time series returns one row per day');
select pg_temp.expect_fail($$select admin_set_setting('maintenance', '{"on": true}')$$, 'moderator cannot change platform settings (super admin only)');
reset role;
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
select admin_set_setting('announcement', '{"on": true, "ar": "صيانة الليلة", "en": "Maintenance tonight"}');
select pg_temp.check((select value->>'en' from platform_settings where key = 'announcement') = 'Maintenance tonight', 'super admin sets the announcement');
select pg_temp.expect_fail($$select admin_set_setting('features', '{"payments": true}')$$, 'unknown feature switch is rejected');
select pg_temp.expect_fail($$select admin_set_setting('maintenance', '{"on": "yes"}')$$, 'maintenance switch must be a boolean');
select pg_temp.expect_fail($$select admin_set_setting('announcement', jsonb_build_object('on', true, 'ar', repeat('x', 300), 'en', ''))$$, 'announcement length is limited');
select admin_set_setting('announcement', '{"on": false, "ar": "", "en": ""}');
select admin_set_setting('features', '{"uploads": false}');
reset role;
select pg_temp.as_user('d2000000-0000-0000-0000-000000000002');
select pg_temp.expect_fail($$insert into works (owner_id, title) values (auth.uid(), 'While paused')$$, 'paused uploads are blocked in the database');
reset role;
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
select admin_set_setting('features', '{"uploads": true, "signups": true, "messaging": true, "opportunities": true}');
reset role;
select pg_temp.as_user('d2000000-0000-0000-0000-000000000002');
insert into works (owner_id, title) values (auth.uid(), 'After resume');
select pg_temp.check(exists (select 1 from works where title = 'After resume'), 'uploads work again after resuming');
reset role;
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
select admin_set_setting('features', '{"messaging": false, "opportunities": false, "signups": false}');
reset role;
select set_config('request.jwt.claims', '', false);
-- run as table owner so only the feature switch can stop these inserts (not RLS), and check the reason
do $$
declare m text;
begin
  begin insert into messages (conversation_id, sender_id, body, client_id) select c.id, p.id, 'hi', gen_random_uuid() from conversations c, profiles p limit 1; m := 'inserted'; exception when others then m := sqlerrm; end;
  raise notice '% : paused messaging blocks new messages (%)', case when m like 'feature paused%' then 'PASS' else 'FAIL' end, m;
  if m not like 'feature paused%' then raise exception 'FAIL: messaging switch'; end if;
  begin insert into opportunities (company_id, title, description) select id, 'Paused opp', 'x' from profiles where account_type = 'company' limit 1; m := 'inserted'; exception when others then m := sqlerrm; end;
  raise notice '% : paused opportunities block new posts (%)', case when m like 'feature paused%' then 'PASS' else 'FAIL' end, m;
  if m not like 'feature paused%' then raise exception 'FAIL: opportunities switch'; end if;
  begin insert into profiles (id, username, display_name) values (gen_random_uuid(), 'paused_signup', 'P'); m := 'inserted'; exception when others then m := sqlerrm; end;
  raise notice '% : paused sign-ups block new profiles (%)', case when m like 'feature paused%' then 'PASS' else 'FAIL' end, m;
  if m not like 'feature paused%' then raise exception 'FAIL: signups switch'; end if;
end $$;
select set_config('wahaj.trusted', '', false);
update platform_settings set value = '{"signups": true, "messaging": true, "opportunities": true, "uploads": true}' where key = 'features';
select pg_temp.check(feature_on('messaging') and feature_on('signups') and feature_on('opportunities') and feature_on('uploads'), 'all features back on');
select pg_temp.check((select count(*) from moderation_log where action = 'set_setting') >= 2, 'settings changes are audited');

-- ===== Terms, blocked list, account deletion (0008) =====
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select pg_temp.check((select terms_accepted_at is not null from get_my_account()), 'terms acceptance recorded at signup');
select pg_temp.check((select count(*) from my_blocked_users()) >= 1, 'blocker can list blocked users');
reset role;
select pg_temp.as_user('77777777-7777-7777-7777-777777777777');
select pg_temp.check((select count(*) from my_blocked_users()) = 0, 'blocked user does not see blocker list');
select pg_temp.expect_fail($$select delete_my_account('yes')$$, 'deletion requires exact confirmation');
select set_config('request.jwt.claims', json_build_object('sub', auth.uid(), 'iat', extract(epoch from now())::bigint - 3600)::text, false);
select pg_temp.expect_fail($$select delete_my_account('DELETE')$$, 'deletion requires recent re-authentication');
select set_config('request.jwt.claims', '', false);
select delete_my_account('DELETE');
reset role;
select pg_temp.check(not exists (select 1 from auth.users where id='77777777-7777-7777-7777-777777777777') and not exists (select 1 from profiles where id='77777777-7777-7777-7777-777777777777') and not exists (select 1 from reports where reporter_id='77777777-7777-7777-7777-777777777777'), 'account deletion removes auth user, profile and related rows');
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select pg_temp.expect_fail($$select delete_my_account('DELETE')$$, 'deletion blocked while stored files remain');
reset role;
select pg_temp.as_user(null);
select pg_temp.expect_fail($$select delete_my_account('DELETE')$$, 'anon cannot call delete_my_account');
select pg_temp.expect_fail($$select terms_accepted_at from profiles limit 1$$, 'terms fields are private');
reset role;

-- ===== Profile designer (0026) =====
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
update profiles set profile_design = '{"v":1,"template":"gallery","accent":"sand","header":"band","layout":"showcase","stats":false,"featured":null,"sections":["works","about","skills"]}' where id = auth.uid();
select pg_temp.check((select profile_design->>'template' from profiles where id = auth.uid()) = 'gallery', 'owner saves own profile design');
select pg_temp.expect_fail($$update profiles set profile_design = '{"v":1,"template":"gallery","accent":"#ff0000","header":"band","layout":"grid","stats":true,"sections":["works"]}' where id = auth.uid()$$, 'design rejects free-form colours');
select pg_temp.expect_fail($$update profiles set profile_design = '{"v":1,"template":"gallery","accent":"navy","header":"band","layout":"grid","stats":true,"sections":["works"],"css":"body{}"}' where id = auth.uid()$$, 'design rejects unknown keys');
select pg_temp.expect_fail($$update profiles set profile_design = '{"v":1,"template":"gallery","accent":"navy","header":"band","layout":"grid","stats":true,"sections":["about"]}' where id = auth.uid()$$, 'design cannot hide works');
select pg_temp.expect_fail($$update profiles set profile_design = '{"v":1,"template":"gallery","accent":"navy","header":"band","layout":"grid","stats":true,"sections":["works","works"]}' where id = auth.uid()$$, 'design rejects duplicate sections');
select pg_temp.expect_fail($$update profiles set profile_design = '{"v":1,"template":"gallery","accent":"navy","header":"band","layout":"grid","stats":true,"featured":"javascript:alert(1)","sections":["works"]}' where id = auth.uid()$$, 'design featured must be a uuid');
update profiles set profile_design = '{"v":1,"template":"quiet","accent":"navy","header":"standard","layout":"grid","stats":true,"sections":["works"]}' where id = '22222222-2222-2222-2222-222222222222';
select pg_temp.check((select profile_design from profiles where username = 'khalid') is null, 'cannot edit another profile design');
reset role;
select pg_temp.as_user(null);
select pg_temp.check((select profile_design->>'accent' from profiles where username = 'noura') = 'sand', 'profile design is public (BR-03)');
select pg_temp.check((select count(cover_key) + count(profile_template) >= 0 from profiles), 'cover and template are readable');
select pg_temp.expect_fail($$update profiles set profile_design = null$$, 'anon cannot change designs');
reset role;

-- Default privileges: future objects are closed to clients
create table public.zz_future_table (id int);
create function public.zz_future_fn() returns int language sql as 'select 1';
select pg_temp.check(not has_table_privilege('anon','public.zz_future_table','SELECT') and not has_table_privilege('authenticated','public.zz_future_table','SELECT'), 'new tables get no client privileges by default');
select pg_temp.check(not has_function_privilege('anon','public.zz_future_fn()','EXECUTE'), 'new functions not executable by anon by default');
drop table public.zz_future_table; drop function public.zz_future_fn();
-- Every security definer function pins search_path
select pg_temp.check(not exists (select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.prosecdef and not exists (select 1 from unnest(coalesce(p.proconfig,'{}')) c where c like 'search_path=%')), 'all SECURITY DEFINER functions pin search_path');
select pg_temp.check(not exists (select 1 from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relkind='r' and not c.relrowsecurity), 'RLS enabled on every public table');

\echo ALL RLS TESTS PASSED
