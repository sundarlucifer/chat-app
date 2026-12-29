-- A new message calls the `push` Edge Function (S-36; Q62, Q71, PRD 3.5).
begin;
create extension if not exists pgtap with schema extensions;

select plan(10);

create function pg_temp.uid(n text) returns uuid language sql as $$
  select ('00000000-0000-0000-0000-00000000036' || n)::uuid
$$;

create function pg_temp.act_as(n text) returns void language sql as $$
  select set_config(
    'request.jwt.claims',
    json_build_object('sub', pg_temp.uid(n), 'role', 'authenticated')::text,
    true
  )
$$;

create function pg_temp.conversation() returns uuid language sql as $$
  select extensions.uuid_generate_v5(
    '6f1d8f0e-3b5a-4c7e-9a2d-1c4b8e5f7a90',
    pg_temp.uid('1')::text || ':' || pg_temp.uid('2')::text
  )
$$;

-- Sends from `n` to the other of the two, as message `m`.
create function pg_temp.send(n text, m text, body text) returns void
language sql as $$
  select pg_temp.act_as(n);
  select public.send_message(
    ('00000000-0000-0000-0000-0000000036f' || m)::uuid,
    pg_temp.conversation(),
    pg_temp.uid(case n when '1' then '2' else '1' end),
    body
  );
$$;

insert into auth.users (id, email)
select pg_temp.uid(n), 's36-' || n || '@example.test'
from unnest(array['1', '2']) as n;
insert into public.profiles (id, username, display_name)
select pg_temp.uid(n), 's36_' || n, 'Push'
from unnest(array['1', '2']) as n;
insert into public.friendships (lower_user_id, higher_user_id)
values (pg_temp.uid('1'), pg_temp.uid('2'));

-- The calls queued since the last one of these. pg_net sends them only after a
-- commit, so this test calls nothing.
create function pg_temp.queued()
returns table (url text, secret text, body jsonb)
language sql as $$
  with calls as (delete from net.http_request_queue returning *)
  select url::text, headers ->> 'x-push-secret',
    convert_from(body, 'utf8')::jsonb
  from calls
$$;

-- This environment's own settings and queue, put back by the rollback.
delete from vault.secrets
where name in ('push_function_url', 'push_function_secret');
delete from net.http_request_queue;

select lives_ok(
  $$select pg_temp.send('1', '1', 'before setup')$$,
  'a message is stored before push is set up'
);
select is_empty('select * from pg_temp.queued()', 'and calls nothing');

select vault.create_secret('http://push.test/push', 'push_function_url');
select vault.create_secret('s36-secret', 'push_function_secret');

select pg_temp.send('1', '2', 'hello');
select results_eq(
  'select * from pg_temp.queued()',
  $$values (
    'http://push.test/push',
    's36-secret',
    jsonb_build_object(
      'type', 'message',
      'sender_id', pg_temp.uid('1'),
      'recipient_id', pg_temp.uid('2'),
      'conversation_id', pg_temp.conversation(),
      'text', 'hello'
    )
  )$$,
  'a message calls the function once, for the other person'
);

select pg_temp.send('2', '3', 'hi');
select results_eq(
  $$select body ->> 'recipient_id' from pg_temp.queued()$$,
  $$select pg_temp.uid('1')::text$$,
  'a reply is for the first sender'
);

select pg_temp.send('2', '3', 'hi');
select is_empty(
  'select * from pg_temp.queued()',
  'a resent message calls nothing'
);

select function_privs_are(
  'public', 'call_push_function', array['jsonb'], 'authenticated', '{}'::text[],
  'signed-in users cannot call the function caller'
);
select function_privs_are(
  'public', 'call_push_function', array['jsonb'], 'anon', '{}'::text[],
  'nor can anonymous ones'
);

-- Make the call itself fail: its owner may no longer read the Vault.
grant create on schema public to authenticated;
alter function public.call_push_function(jsonb) owner to authenticated;
select lives_ok(
  $$select pg_temp.send('1', '4', 'still sent')$$,
  'a failing call does not fail the send'
);
select is_empty('select * from pg_temp.queued()', 'with nothing queued');
select is(
  (select count(*) from public.messages
    where id = '00000000-0000-0000-0000-0000000036f4'),
  1::bigint,
  'and the message is stored'
);

select * from finish();
rollback;
