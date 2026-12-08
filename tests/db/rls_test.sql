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

-- Fixtures (superuser)
insert into auth.users (id, email, raw_user_meta_data) values
 ('11111111-1111-1111-1111-111111111111', 'a@test.local', '{"age_confirmed":true,"username":"noura","display_name":"نورة"}'),
 ('22222222-2222-2222-2222-222222222222', 'b@test.local', '{"age_confirmed":true,"username":"khalid","account_type":"admin"}'),
 ('33333333-3333-3333-3333-333333333333', 'c@test.local', '{"age_confirmed":true,"username":"acme","account_type":"company"}'),
 ('44444444-4444-4444-4444-444444444444', 'd@test.local', '{"age_confirmed":true,"username":"admin1"}');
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
\echo ALL RLS TESTS PASSED
