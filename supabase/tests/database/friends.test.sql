-- `friend_requests`, `friendships`, who can see whose profile, and
-- `search_user` (Q10, Q13, Q52, PRD 3.2).
begin;
create extension if not exists pgtap with schema extensions;

select plan(30);

-- A verified account, finished unless `username` is null.
create function pg_temp.add_user(user_id uuid, username text default null)
returns void language sql as $$
  insert into auth.users (id, email, encrypted_password, email_confirmed_at)
  values (user_id, user_id || '@example.test', 'hash', now());
  insert into public.profiles (id, username, display_name)
  select user_id, username, initcap(username) where username is not null;
$$;

create function pg_temp.uid(n text) returns uuid language sql as $$
  select ('00000000-0000-0000-0000-00000000000' || n)::uuid
$$;

-- Makes the following statements run as a signed-in user.
create function pg_temp.act_as(user_id uuid) returns void language sql as $$
  select set_config(
    'request.jwt.claims',
    jsonb_build_object('sub', user_id, 'role', 'authenticated')::text,
    true
  )
$$;

select pg_temp.add_user(pg_temp.uid('a'), 'alice');
select pg_temp.add_user(pg_temp.uid('b'), 'bob');
select pg_temp.add_user(pg_temp.uid('c'), 'carol');
select pg_temp.add_user(pg_temp.uid('d'), 'dave');
select pg_temp.add_user(pg_temp.uid('e'), 'erin');
select pg_temp.add_user(pg_temp.uid('f'));

-- Alice: friends with Bob, has asked Carol, was asked by Dave. Erin has her
-- own friendship and request, which Alice has no part in.
insert into public.friendships (lower_user_id, higher_user_id) values
  (pg_temp.uid('a'), pg_temp.uid('b')),
  (pg_temp.uid('c'), pg_temp.uid('e'));
insert into public.friend_requests (sender_id, recipient_id) values
  (pg_temp.uid('a'), pg_temp.uid('c')),
  (pg_temp.uid('d'), pg_temp.uid('a')),
  (pg_temp.uid('b'), pg_temp.uid('e'));

select throws_ok(
  $$insert into public.friend_requests (sender_id, recipient_id)
    values (pg_temp.uid('a'), pg_temp.uid('c'))$$,
  '23505', null, 'a second pending request for the same pair is rejected'
);
select throws_ok(
  $$insert into public.friend_requests (sender_id, recipient_id)
    values (pg_temp.uid('a'), pg_temp.uid('a'))$$,
  '23514', null, 'a request to yourself is rejected'
);
select throws_ok(
  $$insert into public.friend_requests (sender_id, recipient_id)
    values (pg_temp.uid('a'), pg_temp.uid('f'))$$,
  '23503', null, 'an unfinished account cannot be sent a request'
);
select throws_ok(
  $$insert into public.friendships (lower_user_id, higher_user_id)
    values (pg_temp.uid('b'), pg_temp.uid('a'))$$,
  '23514', null, 'a friendship is stored in one order only'
);

set local role authenticated;
select pg_temp.act_as(pg_temp.uid('a'));

-- Search.
select results_eq(
  $$select * from public.search_user('erin')$$,
  $$values ('none', pg_temp.uid('e'), 'erin', 'Erin')$$,
  'search: no relation'
);
select results_eq(
  $$select * from public.search_user('alice')$$,
  $$values ('self', pg_temp.uid('a'), 'alice', 'Alice')$$,
  'search: self'
);
select results_eq(
  $$select * from public.search_user('bob')$$,
  $$values ('friends', pg_temp.uid('b'), 'bob', 'Bob')$$,
  'search: friends'
);
select results_eq(
  $$select * from public.search_user('carol')$$,
  $$values ('outgoing', pg_temp.uid('c'), 'carol', 'Carol')$$,
  'search: outgoing request'
);
select results_eq(
  $$select * from public.search_user('dave')$$,
  $$values ('incoming', pg_temp.uid('d'), 'dave', 'Dave')$$,
  'search: incoming request'
);
select results_eq(
  $$select * from public.search_user('nobody')$$,
  $$values ('not_found', null::uuid, null::text, null::text)$$,
  'search: not found'
);
select results_eq(
  $$select relation, username from public.search_user('ErIn')$$,
  $$values ('none', 'erin')$$,
  'search ignores case'
);
select results_eq(
  $$select s.relation
    from unnest(array['eri', 'erin%', '_rin', ' erin', '@erin', null])
      with ordinality as q (input, n)
    cross join lateral public.search_user(q.input) as s
    order by q.n$$,
  $$select 'not_found' from generate_series(1, 6)$$,
  'search matches only the exact username'
);

-- What Alice can read.
select results_eq(
  'select username from public.profiles order by username',
  $$values ('alice'), ('bob'), ('carol'), ('dave')$$,
  'a user sees only their own, friends and request counterparts'
);
select results_eq(
  $$select sender_id, recipient_id from public.friend_requests
    order by sender_id$$,
  $$values (pg_temp.uid('a'), pg_temp.uid('c')),
    (pg_temp.uid('d'), pg_temp.uid('a'))$$,
  'a user reads only requests they are part of'
);
select results_eq(
  'select lower_user_id, higher_user_id from public.friendships',
  $$values (pg_temp.uid('a'), pg_temp.uid('b'))$$,
  'a user reads only friendships they are part of'
);
select is_empty(
  $$update public.profiles set display_name = 'Hacked'
    where id <> pg_temp.uid('a') returning 1$$,
  'seeing a profile does not allow updating it'
);

-- No direct writes.
select throws_ok(
  $$insert into public.friend_requests (sender_id, recipient_id)
    values (pg_temp.uid('a'), pg_temp.uid('e'))$$,
  '42501', null, 'a client cannot insert a request'
);
select throws_ok(
  $$insert into public.friendships (lower_user_id, higher_user_id)
    values (pg_temp.uid('a'), pg_temp.uid('e'))$$,
  '42501', null, 'a client cannot insert a friendship'
);
select throws_ok(
  'update public.friend_requests set recipient_id = sender_id',
  '42501', null, 'a client cannot update a request'
);
select throws_ok(
  'delete from public.friend_requests',
  '42501', null, 'a client cannot delete a request'
);
select throws_ok(
  'delete from public.friendships',
  '42501', null, 'a client cannot delete a friendship'
);

-- The other side of a relation.
select pg_temp.act_as(pg_temp.uid('c'));
select results_eq(
  $$select relation from public.search_user('alice')$$,
  $$values ('incoming')$$,
  'the recipient of a request sees it as incoming'
);
select pg_temp.act_as(pg_temp.uid('b'));
select results_eq(
  $$select relation from public.search_user('alice')$$,
  $$values ('friends')$$,
  'a friendship is seen from both sides'
);
-- Bob has the higher id in his friendship with Alice, and has asked Erin.
select results_eq(
  'select username from public.profiles order by username',
  $$values ('alice'), ('bob'), ('erin')$$,
  'the higher-id friend sees the other profile too'
);
select results_eq(
  'select lower_user_id, higher_user_id from public.friendships',
  $$values (pg_temp.uid('a'), pg_temp.uid('b'))$$,
  'the higher-id friend reads the friendship too'
);

set local role anon;
set local request.jwt.claims = '{"role": "anon"}';

select throws_ok(
  $$select * from public.search_user('alice')$$,
  '42501', null, 'a signed-out client cannot search'
);
select throws_ok(
  'select 1 from public.friend_requests',
  '42501', null, 'a signed-out client cannot read requests'
);
select throws_ok(
  'select 1 from public.friendships',
  '42501', null, 'a signed-out client cannot read friendships'
);

reset role;
delete from public.friendships where lower_user_id = pg_temp.uid('a');
set local role authenticated;
select pg_temp.act_as(pg_temp.uid('a'));

select is_empty(
  $$select 1 from public.profiles where id = pg_temp.uid('b')$$,
  'a former friend is no longer visible'
);

reset role;
delete from auth.users where id = pg_temp.uid('a');

select is_empty(
  $$select 1 from public.friend_requests
    where pg_temp.uid('a') in (sender_id, recipient_id)$$,
  'deleting an account deletes its requests'
);

select * from finish();
rollback;
