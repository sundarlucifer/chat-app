-- Friend changes are broadcast to both people's private topics (S-20). That
-- they arrive, and only for the right person, is tested in
-- test_integration/friends_live_test.dart.
begin;
create extension if not exists pgtap with schema extensions;

select plan(6);

create function pg_temp.uid(n text) returns uuid language sql as $$
  select ('00000000-0000-0000-0000-00000000002' || n)::uuid
$$;

insert into auth.users (id, email, encrypted_password, email_confirmed_at)
select pg_temp.uid(n), n || '-live@example.test', 'hash', now()
from unnest(array['1', '2']) as n;
insert into public.profiles (id, username, display_name)
select pg_temp.uid(n), 'live_' || n, 'Live' from unnest(array['1', '2']) as n;

-- The topics told since the last call.
create function pg_temp.told() returns setof text language sql as $$
  with sent as (
    delete from realtime.messages
    where event = 'friends_changed' and private
    returning topic
  )
  select topic from sent order by topic
$$;

create function pg_temp.both() returns text[] language sql as $$
  select array['friends:' || pg_temp.uid('1'), 'friends:' || pg_temp.uid('2')]
$$;

insert into public.friend_requests (sender_id, recipient_id)
values (pg_temp.uid('1'), pg_temp.uid('2'));
select results_eq(
  'select pg_temp.told()', 'select unnest(pg_temp.both())',
  'a new request tells both people'
);

delete from public.friend_requests where sender_id = pg_temp.uid('1');
select results_eq(
  'select pg_temp.told()', 'select unnest(pg_temp.both())',
  'a removed request tells both people'
);

insert into public.friendships (lower_user_id, higher_user_id)
values (pg_temp.uid('1'), pg_temp.uid('2'));
select results_eq(
  'select pg_temp.told()', 'select unnest(pg_temp.both())',
  'a new friendship tells both people'
);

delete from public.friendships where lower_user_id = pg_temp.uid('1');
select results_eq(
  'select pg_temp.told()', 'select unnest(pg_temp.both())',
  'an unfriend tells both people'
);

select policies_are(
  'realtime', 'messages',
  array[
    'Users receive their own friend updates',
    'Users receive their own message updates'
  ],
  'the only topic rules are the ones for reading your own'
);

select ok(
  not has_function_privilege(
    'authenticated', 'public.notify_friends_changed()', 'execute'
  ),
  'users cannot call the trigger function'
);

select * from finish();
rollback;
