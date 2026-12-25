-- `profiles`: creation with the auth user, constraints and RLS (Q9, PRD 4.3).
begin;
create extension if not exists pgtap with schema extensions;

select plan(22);

-- Creates an auth user the way a signup does: the profile fields arrive as
-- user metadata.
create function pg_temp.sign_up(
  user_id uuid, username text, display_name text, confirmed boolean default true
) returns void language sql as $$
  insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at)
  values (
    user_id,
    user_id || '@example.test',
    jsonb_build_object('username', username, 'display_name', display_name),
    case when confirmed then now() end
  )
$$;

select pg_temp.sign_up(
  '00000000-0000-0000-0000-00000000000a', 'Alice_1', '  Alice  ');
select pg_temp.sign_up(
  '00000000-0000-0000-0000-00000000000b', 'bob', 'Bob', false);

select results_eq(
  $$select username, display_name from public.profiles
    where id = '00000000-0000-0000-0000-00000000000a'$$,
  $$values ('alice_1', 'Alice')$$,
  'a signup creates the profile, lowercased and trimmed'
);

select throws_ok(
  $$select pg_temp.sign_up(gen_random_uuid(), 'ab', 'x')$$,
  '23514', null, 'a 2-character username is rejected'
);
select throws_ok(
  $$select pg_temp.sign_up(gen_random_uuid(), repeat('a', 21), 'x')$$,
  '23514', null, 'a 21-character username is rejected'
);
select throws_ok(
  $$select pg_temp.sign_up(gen_random_uuid(), 'al ice', 'x')$$,
  '23514', null, 'a username with other characters is rejected'
);
select throws_ok(
  $$select pg_temp.sign_up(gen_random_uuid(), 'BOB', 'x')$$,
  '23505', null, 'a username held by an unverified account is taken'
);
select throws_ok(
  $$select pg_temp.sign_up(gen_random_uuid(), null, 'x')$$,
  '23502', null, 'a signup without a username is rejected'
);
select throws_ok(
  $$select pg_temp.sign_up(gen_random_uuid(), 'carol', null)$$,
  '23502', null, 'a signup without a display name is rejected'
);
select throws_ok(
  $$select pg_temp.sign_up(gen_random_uuid(), 'carol', E' \t\n\u00a0\u3000 ')$$,
  '23514', null, 'a display name of only whitespace is rejected'
);
select throws_ok(
  $$select pg_temp.sign_up(gen_random_uuid(), 'carol', repeat('a', 31))$$,
  '23514', null, 'a 31-character display name is rejected'
);
select lives_ok(
  $$select pg_temp.sign_up(
    gen_random_uuid(), repeat('c', 20), ' ' || repeat('a', 30) || ' ')$$,
  'the limits are inclusive and apply after trimming'
);
select throws_ok(
  $$update public.profiles set username = 'Alice_1'
    where id = '00000000-0000-0000-0000-00000000000a'$$,
  '23514', null, 'the table itself rejects an uppercase username'
);

-- As Alice.
set local role authenticated;
set local request.jwt.claims =
  '{"sub": "00000000-0000-0000-0000-00000000000a", "role": "authenticated"}';

select results_eq(
  'select username from public.profiles',
  $$values ('alice_1')$$,
  'a user reads only their own profile'
);
select lives_ok(
  $$update public.profiles set display_name = ' Al '$$,
  'a user can update their display name'
);
select results_eq(
  'select display_name from public.profiles',
  $$values ('Al')$$,
  'an updated display name is trimmed'
);
select throws_ok(
  $$update public.profiles set display_name = '   '$$,
  '23514', null, 'an update to an empty display name is rejected'
);
select is_empty(
  $$update public.profiles set display_name = 'Hacked'
    where id = '00000000-0000-0000-0000-00000000000b' returning 1$$,
  'a user cannot update another profile'
);
select throws_ok(
  $$update public.profiles set username = 'alice_2'$$,
  '42501', null, 'a user cannot change their username'
);
select throws_ok(
  $$insert into public.profiles (id, username, display_name)
    values (gen_random_uuid(), 'mallory', 'M')$$,
  '42501', null, 'a client cannot insert a profile'
);
select throws_ok(
  'delete from public.profiles',
  '42501', null, 'a client cannot delete a profile'
);

set local role anon;
set local request.jwt.claims = '{"role": "anon"}';

select throws_ok(
  'select 1 from public.profiles',
  '42501', null, 'a signed-out client cannot read profiles'
);

reset role;

select results_eq(
  $$select display_name from public.profiles
    where id = '00000000-0000-0000-0000-00000000000b'$$,
  $$values ('Bob')$$,
  'the other profile is unchanged'
);

delete from auth.users where id = '00000000-0000-0000-0000-00000000000a';

select is_empty(
  $$select 1 from public.profiles
    where id = '00000000-0000-0000-0000-00000000000a'$$,
  'deleting the auth user deletes the profile'
);

select * from finish();
rollback;
