-- `prepare_signup`: what a client calls before `signUp` (Q9, Q44).
begin;
create extension if not exists pgtap with schema extensions;

select plan(11);

insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at)
values
  (
    '00000000-0000-0000-0000-00000000000a', 'verified@example.test',
    '{"username": "verified", "display_name": "V"}', now()
  ),
  (
    '00000000-0000-0000-0000-00000000000b', 'pending@example.test',
    '{"username": "pending", "display_name": "P"}', null
  );

-- A signup is made signed out.
set local role anon;

select is(
  public.prepare_signup('Verified@Example.test', 'newname'),
  'already_registered',
  'a verified email is already registered, whatever its case'
);
select is(
  public.prepare_signup('verified@example.test', 'pending'),
  'already_registered',
  'already registered wins over username taken'
);
select is(
  public.prepare_signup('new@example.test', 'Verified'),
  'username_taken',
  'a username is taken whatever its case'
);
select is(
  public.prepare_signup('new@example.test', 'pending'),
  'username_taken',
  'an unverified account reserves its username'
);
select is(
  public.prepare_signup('pending@example.test', 'verified'),
  'username_taken',
  'a repeated signup cannot take a username in use'
);
select is(
  public.prepare_signup('new@example.test', 'newname'),
  'ready',
  'an unused email and username are ready'
);

reset role;
select is(
  (select count(*)::int from public.profiles
    where username in ('verified', 'pending')),
  2,
  'none of those calls removed an account'
);

set local role anon;
select is(
  public.prepare_signup('Pending@Example.test', 'pending'),
  'ready',
  'an unverified account can sign up again with its own username'
);

reset role;
select is_empty(
  $$select 1 from auth.users
    where id = '00000000-0000-0000-0000-00000000000b'$$,
  'the unverified account is removed'
);
select is_empty(
  $$select 1 from public.profiles where username = 'pending'$$,
  'its profile is removed and the username is free'
);
select is(
  (select count(*)::int from public.profiles where username = 'verified'),
  1,
  'the verified account is untouched'
);

select * from finish();
rollback;
