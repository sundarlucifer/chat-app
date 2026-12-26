-- `reset_password`: the last step of Forgot password, which keeps the
-- account's other sessions (Q7, Q8).
begin;
create extension if not exists pgtap with schema extensions;

select plan(9);

insert into auth.users (id, email, encrypted_password, email_confirmed_at)
values
  ('00000000-0000-0000-0000-00000000000a', 'a@example.test', 'old', now()),
  ('00000000-0000-0000-0000-00000000000b', 'b@example.test', 'old', now());

-- Makes the following statements run as user `a`, whose session began with
-- `method`, `age` ago.
create function pg_temp.act_as(method text, age interval default '0')
returns void language sql as $$
  select set_config(
    'request.jwt.claims',
    jsonb_build_object(
      'sub', '00000000-0000-0000-0000-00000000000a',
      'role', 'authenticated',
      'amr', jsonb_build_array(jsonb_build_object(
        'method', method,
        'timestamp', extract(epoch from now() - age)::bigint
      ))
    )::text,
    true
  )
$$;

set local role anon;
select throws_ok(
  $$select public.reset_password('new-password')$$,
  '42501', null, 'a signed-out caller cannot reset a password'
);

set local role authenticated;

select pg_temp.act_as('password');
select throws_ok(
  $$select public.reset_password('new-password')$$,
  '42501', null, 'a password login cannot reset the password'
);

select pg_temp.act_as('otp', '61 minutes');
select throws_ok(
  $$select public.reset_password('new-password')$$,
  '42501', null, 'a code verified over an hour ago cannot reset the password'
);

select pg_temp.act_as('otp');
select throws_ok(
  $$select public.reset_password('short77')$$,
  '23514', null, 'a password under 8 characters is rejected'
);
select throws_ok(
  $$select public.reset_password(repeat('a', 73))$$,
  '23514', null, 'a password over 72 bytes is rejected'
);
select throws_ok(
  $$select public.reset_password(null)$$,
  '23514', null, 'a missing password is rejected'
);
select lives_ok(
  $$select public.reset_password('new-password')$$,
  'a freshly verified code can reset the password'
);

reset role;

select ok(
  (
    select encrypted_password
      = extensions.crypt('new-password', encrypted_password)
    from auth.users where id = '00000000-0000-0000-0000-00000000000a'
  ),
  'the new password is stored as a bcrypt hash'
);
select is(
  (
    select encrypted_password from auth.users
    where id = '00000000-0000-0000-0000-00000000000b'
  ),
  'old',
  'other accounts keep their password'
);

select * from finish();
rollback;
