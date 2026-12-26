-- `profiles` and `complete_profile`: the last step of signup, constraints and
-- RLS (Q9, Q73, PRD 4.3).
begin;
create extension if not exists pgtap with schema extensions;

select plan(27);

create function pg_temp.add_user(
  user_id uuid, verified boolean default true, password text default 'hash'
) returns void language sql as $$
  insert into auth.users (id, email, encrypted_password, email_confirmed_at)
  values (
    user_id,
    user_id || '@example.test',
    password,
    case when verified then now() end
  )
$$;

-- Makes the following statements run as a signed-in user.
create function pg_temp.act_as(user_id uuid) returns void language sql as $$
  select set_config(
    'request.jwt.claims',
    jsonb_build_object('sub', user_id, 'role', 'authenticated')::text,
    true
  )
$$;

select pg_temp.add_user('00000000-0000-0000-0000-00000000000a');
select pg_temp.add_user('00000000-0000-0000-0000-00000000000b');
select pg_temp.add_user('00000000-0000-0000-0000-00000000000c');
select pg_temp.add_user('00000000-0000-0000-0000-00000000000d', false);
select pg_temp.add_user('00000000-0000-0000-0000-00000000000e', true, null);

select is_empty(
  'select 1 from public.profiles',
  'a new auth user has no profile'
);

set local role authenticated;

select pg_temp.act_as('00000000-0000-0000-0000-00000000000d');
select throws_ok(
  $$select public.complete_profile('dave', 'Dave')$$,
  '42501', null, 'an unverified user cannot create a profile'
);
select pg_temp.act_as('00000000-0000-0000-0000-00000000000e');
select throws_ok(
  $$select public.complete_profile('erin', 'Erin')$$,
  '42501', null, 'a user with no password cannot create a profile'
);

select pg_temp.act_as('00000000-0000-0000-0000-00000000000a');
select throws_ok(
  $$select public.complete_profile('ab', 'x')$$,
  '23514', null, 'a 2-character username is rejected'
);
select throws_ok(
  $$select public.complete_profile(repeat('a', 21), 'x')$$,
  '23514', null, 'a 21-character username is rejected'
);
select throws_ok(
  $$select public.complete_profile('al ice', 'x')$$,
  '23514', null, 'a username with other characters is rejected'
);
select throws_ok(
  $$select public.complete_profile(null, 'x')$$,
  '23502', null, 'a missing username is rejected'
);
select throws_ok(
  $$select public.complete_profile('alice', null)$$,
  '23502', null, 'a missing display name is rejected'
);
select throws_ok(
  $$select public.complete_profile('alice', E' \t\n\u00a0\u3000 ')$$,
  '23514', null, 'a display name of only whitespace is rejected'
);
select throws_ok(
  $$select public.complete_profile('alice', repeat('a', 31))$$,
  '23514', null, 'a 31-character display name is rejected'
);
select is(
  public.complete_profile('Alice_1', '  Alice  '),
  'created',
  'a verified user with a password creates their profile'
);
select results_eq(
  'select username, display_name from public.profiles',
  $$values ('alice_1', 'Alice')$$,
  'the username is lowercased and the display name trimmed'
);
select is(
  public.complete_profile('alice_2', 'Other'),
  'already_set_up',
  'a second call changes nothing'
);

select pg_temp.act_as('00000000-0000-0000-0000-00000000000b');
select is(
  public.complete_profile('ALICE_1', 'Bob'),
  'username_taken',
  'a username is taken whatever its case'
);
select is(
  public.complete_profile(repeat('b', 20), ' ' || repeat('a', 30) || ' '),
  'created',
  'the limits are inclusive and apply after trimming'
);

-- As Alice.
select pg_temp.act_as('00000000-0000-0000-0000-00000000000a');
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
    values ('00000000-0000-0000-0000-00000000000c', 'mallory', 'M')$$,
  '42501', null, 'a client cannot insert a profile directly'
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
select throws_ok(
  $$select public.complete_profile('mallory', 'M')$$,
  '42501', null, 'a signed-out client cannot create a profile'
);

reset role;

select throws_ok(
  $$update public.profiles set username = 'Alice_1'
    where id = '00000000-0000-0000-0000-00000000000a'$$,
  '23514', null, 'the table itself rejects an uppercase username'
);

delete from auth.users where id = '00000000-0000-0000-0000-00000000000a';

select is_empty(
  $$select 1 from public.profiles
    where id = '00000000-0000-0000-0000-00000000000a'$$,
  'deleting the auth user deletes the profile'
);

select * from finish();
rollback;
