-- A new message is broadcast to both participants' private topics (S-26).
begin;
create extension if not exists pgtap with schema extensions;

select plan(5);

create function pg_temp.uid(n text) returns uuid language sql as $$
  select ('00000000-0000-0000-0000-00000000026' || n)::uuid
$$;

create function pg_temp.act_as(n text) returns void language sql as $$
  select set_config(
    'request.jwt.claims',
    json_build_object('sub', pg_temp.uid(n), 'role', 'authenticated')::text,
    true
  )
$$;

insert into auth.users (id, email, encrypted_password, email_confirmed_at)
select pg_temp.uid(n), n || '-msg-live@example.test', 'hash', now()
from unnest(array['1', '2']) as n;
insert into public.profiles (id, username, display_name)
select pg_temp.uid(n), 'msg_live_' || n, 'Live'
from unnest(array['1', '2']) as n;
insert into public.friendships (lower_user_id, higher_user_id)
values (pg_temp.uid('1'), pg_temp.uid('2'));

-- The topics told of a message since the last call.
create function pg_temp.told() returns setof text language sql as $$
  with sent as (
    delete from realtime.messages
    where event = 'messages_changed' and private
    returning topic
  )
  select topic from sent order by topic
$$;

create function pg_temp.send() returns void language sql as $$
  select public.send_message(
    '00000000-0000-0000-0000-0000000002ff',
    extensions.uuid_generate_v5(
      '6f1d8f0e-3b5a-4c7e-9a2d-1c4b8e5f7a90',
      pg_temp.uid('1')::text || ':' || pg_temp.uid('2')::text
    ),
    pg_temp.uid('2'),
    'hi'
  )
$$;

-- Rows left by earlier use of the local database.
delete from realtime.messages where event = 'messages_changed';

select pg_temp.act_as('1');
select pg_temp.send();
select results_eq(
  'select pg_temp.told()',
  $$values ('messages:' || pg_temp.uid('1')),
           ('messages:' || pg_temp.uid('2'))$$,
  'a new message tells both people'
);

select pg_temp.send();
select is_empty('select pg_temp.told()', 'a retried send tells nobody');

select ok(
  not has_function_privilege(
    'authenticated', 'public.notify_messages_changed()', 'execute'
  ),
  'users cannot call the trigger function'
);

-- The policy, read as the server does when a user joins a topic.
insert into realtime.messages (topic, extension, event, private)
values ('messages:' || pg_temp.uid('1'), 'broadcast', 'probe', true);

select set_config('realtime.topic', 'messages:' || pg_temp.uid('1'), true);
set local role authenticated;
select isnt_empty(
  $$select 1 from realtime.messages where event = 'probe'$$,
  'a user can read their own message topic'
);

select pg_temp.act_as('2');
select is_empty(
  $$select 1 from realtime.messages where event = 'probe'$$,
  'and nobody else can'
);

select * from finish();
rollback;
