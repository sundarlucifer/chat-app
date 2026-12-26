-- The signed-out side of signup: `is_email_registered`, and discarding
-- passwords set before the address was verified (Q44, Q73).
begin;
create extension if not exists pgtap with schema extensions;

select plan(8);

insert into auth.users
  (id, email, encrypted_password, confirmation_sent_at, email_confirmed_at)
values
  (
    '00000000-0000-0000-0000-00000000000a', 'done@example.test',
    'hash', now(), now()
  ),
  (
    '00000000-0000-0000-0000-00000000000b', 'unfinished@example.test',
    'hash', now(), now()
  ),
  (
    '00000000-0000-0000-0000-00000000000c', 'pending@example.test',
    'planted', now(), null
  ),
  -- Created by an admin: no code was ever sent.
  (
    '00000000-0000-0000-0000-00000000000d', 'admin@example.test',
    'hash', null, null
  );
insert into public.profiles (id, username, display_name)
values ('00000000-0000-0000-0000-00000000000a', 'done', 'Done');

set local role anon;

select ok(
  public.is_email_registered('Done@Example.test'),
  'a finished account is registered, whatever the case of the email'
);
select ok(
  not public.is_email_registered('unfinished@example.test'),
  'an unfinished account is not registered'
);
select ok(
  not public.is_email_registered('pending@example.test'),
  'an unverified account is not registered'
);
select ok(
  not public.is_email_registered('new@example.test'),
  'an unused email is not registered'
);

reset role;

update auth.users set email_confirmed_at = now()
where id in (
  '00000000-0000-0000-0000-00000000000c',
  '00000000-0000-0000-0000-00000000000d'
);

select is(
  (select encrypted_password::text from auth.users
    where id = '00000000-0000-0000-0000-00000000000c'),
  null,
  'verifying discards a password set before verification'
);
select is(
  (select encrypted_password::text from auth.users
    where id = '00000000-0000-0000-0000-00000000000d'),
  'hash',
  'an admin-created account keeps its password'
);

update auth.users set encrypted_password = 'chosen'
where id = '00000000-0000-0000-0000-00000000000c';
update auth.users set email_confirmed_at = now()
where id = '00000000-0000-0000-0000-00000000000c';

select is(
  (select encrypted_password::text from auth.users
    where id = '00000000-0000-0000-0000-00000000000c'),
  'chosen',
  'a password set after verification is kept'
);
select is(
  (select encrypted_password::text from auth.users
    where id = '00000000-0000-0000-0000-00000000000b'),
  'hash',
  'other accounts are untouched'
);

select * from finish();
rollback;
