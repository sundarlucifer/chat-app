-- Push token registration (S-35; Q8, Q64, PRD 3.5).
begin;
create extension if not exists pgtap with schema extensions;

select plan(16);

create function pg_temp.uid(n text) returns uuid language sql as $$
  select ('00000000-0000-0000-0000-00000000035' || n)::uuid
$$;

-- Makes the following statements run as a signed-in user.
create function pg_temp.act_as(n text) returns void language sql as $$
  select set_config(
    'request.jwt.claims',
    json_build_object('sub', pg_temp.uid(n), 'role', 'authenticated')::text,
    true
  )
$$;

-- The stored token of each of the two users, as `a:token`.
create function pg_temp.tokens() returns text[] language sql
security definer as $$
  select coalesce(
    array_agg(right(user_id::text, 1) || ':' || token order by user_id),
    '{}'
  )
  from public.push_tokens
  where user_id in (pg_temp.uid('a'), pg_temp.uid('b'))
$$;

insert into auth.users (id, email)
select pg_temp.uid(n), 's35-' || n || '@example.test'
from unnest(array['a', 'b']) as n;

insert into public.profiles (id, username, display_name)
select pg_temp.uid(n), 's35_' || n, n
from unnest(array['a', 'b']) as n;

set local role authenticated;
select pg_temp.act_as('a');

select lives_ok(
  $$select public.register_push_token('phone')$$,
  'a user registers a token'
);
select is(pg_temp.tokens(), '{a:phone}', 'the token is stored');

select public.register_push_token('tablet');
select is(
  pg_temp.tokens(), '{a:tablet}',
  'a new registration replaces the previous token'
);

select lives_ok(
  $$select public.register_push_token('tablet')$$,
  'registering the same token again is accepted'
);

select pg_temp.act_as('b');
select public.register_push_token('tablet');
select is(
  pg_temp.tokens(), '{b:tablet}',
  'a token moves to the latest account that registers it'
);

select pg_temp.act_as('a');
select public.register_push_token('phone');

select public.remove_push_token('tablet');
select is(
  pg_temp.tokens(), '{a:phone,b:tablet}',
  'removing another user''s token does nothing'
);

select public.remove_push_token('old-phone');
select is(
  pg_temp.tokens(), '{a:phone,b:tablet}',
  'removing a token that was replaced leaves the newer one'
);

select public.remove_push_token('phone');
select is(
  pg_temp.tokens(), '{b:tablet}',
  'removing the registered token deletes it'
);

select throws_ok(
  $$select public.register_push_token('')$$,
  '23514', null, 'an empty token is refused'
);

select throws_ok(
  'select token from public.push_tokens',
  '42501', null, 'users cannot read tokens'
);
select throws_ok(
  $$insert into public.push_tokens values (pg_temp.uid('a'), 'x')$$,
  '42501', null, 'users cannot insert tokens directly'
);
select throws_ok(
  'delete from public.push_tokens',
  '42501', null, 'users cannot delete tokens directly'
);

set local role anon;
select throws_ok(
  $$select public.register_push_token('x')$$,
  '42501', null, 'signed-out callers cannot register'
);
select throws_ok(
  $$select public.remove_push_token('tablet')$$,
  '42501', null, 'signed-out callers cannot remove'
);

set local role service_role;
select is(
  (select token from public.push_tokens where user_id = pg_temp.uid('b')),
  'tablet',
  'the push sender can read a token'
);
select lives_ok(
  $$delete from public.push_tokens where token = 'tablet'$$,
  'the push sender can delete a dead token'
);

select * from finish();
rollback;
