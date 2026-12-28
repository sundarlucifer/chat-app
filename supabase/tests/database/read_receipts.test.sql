-- Read pointers, `mark_read` and the unread count (S-31; Q66, Q70, PRD 3.6).
begin;
create extension if not exists pgtap with schema extensions;

select plan(35);

create function pg_temp.uid(n text) returns uuid language sql as $$
  select ('00000000-0000-0000-0000-00000000031' || n)::uuid
$$;

-- Makes the following statements run as a signed-in user.
create function pg_temp.act_as(n text) returns void language sql as $$
  select set_config(
    'request.jwt.claims',
    json_build_object('sub', pg_temp.uid(n), 'role', 'authenticated')::text,
    true
  )
$$;

-- The conversation id (Q69) of two users.
create function pg_temp.conversation(x text, y text) returns uuid
language sql as $$
  select extensions.uuid_generate_v5(
    '6f1d8f0e-3b5a-4c7e-9a2d-1c4b8e5f7a90',
    least(pg_temp.uid(x), pg_temp.uid(y))::text || ':'
      || greatest(pg_temp.uid(x), pg_temp.uid(y))::text
  )
$$;

-- a's chat with b.
create function pg_temp.chat() returns uuid language sql as $$
  select pg_temp.conversation('a', 'b')
$$;

create function pg_temp.send(recipient text) returns void language sql as $$
  select public.send_message(
    gen_random_uuid(),
    pg_temp.conversation(right(auth.uid()::text, 1), recipient),
    pg_temp.uid(recipient),
    'hi'
  )
$$;

-- The unread count of each of the signed-in user's chats.
create function pg_temp.unread(chat uuid) returns bigint language sql as $$
  select public.unread_count(c) from public.conversations c where c.id = chat
$$;

-- The topics told of a change since the last call.
create function pg_temp.told() returns setof text
language sql security definer as $$
  with sent as (
    delete from realtime.messages
    where event = 'messages_changed' and private
    returning topic
  )
  select topic from sent order by topic
$$;

-- a is friends with b and c. d is a stranger.
insert into auth.users (id, email, encrypted_password, email_confirmed_at)
select pg_temp.uid(n), n || '-read@example.test', 'hash', now()
from unnest(array['a', 'b', 'c', 'd']) as n;
insert into public.profiles (id, username, display_name)
select pg_temp.uid(n), 'read_' || n, 'Read'
from unnest(array['a', 'b', 'c', 'd']) as n;
insert into public.friendships (lower_user_id, higher_user_id)
values (pg_temp.uid('a'), pg_temp.uid('b')),
       (pg_temp.uid('a'), pg_temp.uid('c'));

set local role authenticated;

-- a sends 2, then b sends 3; c sends a 1.
select pg_temp.act_as('a');
select pg_temp.send('b');
select pg_temp.send('b');
select pg_temp.act_as('b');
select pg_temp.send('a');
select pg_temp.send('a');
select pg_temp.send('a');
select pg_temp.act_as('c');
select pg_temp.send('a');

-- Unread counts.
select pg_temp.act_as('a');
select is(
  pg_temp.unread(pg_temp.chat()),
  3::bigint,
  'everything from the other person is unread, and my own messages are not'
);
select is(
  pg_temp.unread(pg_temp.conversation('a', 'c')),
  1::bigint,
  'each conversation is counted on its own'
);
select pg_temp.act_as('b');
select is(pg_temp.unread(pg_temp.chat()), 2::bigint, 'and for the other side');

-- Moving the pointer.
reset role;
delete from realtime.messages where event = 'messages_changed';
set local role authenticated;
select pg_temp.act_as('a');
select is(
  public.mark_read(pg_temp.chat(), 4),
  4::bigint,
  'the pointer is set and returned'
);
select results_eq(
  'select pg_temp.told()',
  $$values ('messages:' || pg_temp.uid('a')),
           ('messages:' || pg_temp.uid('b'))$$,
  'a moved pointer tells both people'
);
select is(pg_temp.unread(pg_temp.chat()), 1::bigint, 'the count drops');
select is(
  pg_temp.unread(pg_temp.conversation('a', 'c')),
  1::bigint,
  'other chats are not marked read'
);
select is(
  public.mark_read(pg_temp.chat(), 2),
  4::bigint,
  'an older sequence number does not move the pointer back'
);
select is(
  public.mark_read(pg_temp.chat(), 4),
  4::bigint,
  'the same number again changes nothing'
);
select is_empty(
  'select pg_temp.told()',
  'a pointer that did not move tells nobody'
);
select is(
  public.mark_read(pg_temp.chat(), 1000),
  5::bigint,
  'a number above the maximum is capped'
);
select is(pg_temp.unread(pg_temp.chat()), 0::bigint, 'all is read');
select results_eq(
  'select user_id, last_read_seq from public.read_pointers',
  $$values (pg_temp.uid('a'), 5::bigint)$$,
  'there is one row per user per conversation'
);

select pg_temp.act_as('b');
select pg_temp.send('a');
select pg_temp.act_as('a');
select is(
  pg_temp.unread(pg_temp.chat()),
  1::bigint,
  'a message above a capped pointer is unread'
);

-- Bad values.
select throws_ok(
  $$select public.mark_read(pg_temp.chat(), null)$$,
  '22023', null, 'a missing number is rejected, not capped to the maximum'
);
select throws_ok(
  $$select public.mark_read(pg_temp.chat(), -1)$$,
  '22023', null, 'a negative number is rejected'
);

-- Both pointers, readable by participants.
select pg_temp.act_as('b');
select is(public.mark_read(pg_temp.chat(), 1), 1::bigint, 'b has a pointer');
select results_eq(
  'select user_id, last_read_seq from public.read_pointers order by user_id',
  $$values (pg_temp.uid('a'), 5::bigint), (pg_temp.uid('b'), 1::bigint)$$,
  'a participant reads both pointers'
);

-- No direct writes.
select throws_ok(
  $$insert into public.read_pointers
    values (pg_temp.conversation('a', 'b'), pg_temp.uid('b'), 6)$$,
  '42501', null, 'a client cannot insert a pointer directly'
);
select throws_ok(
  'update public.read_pointers set last_read_seq = 0',
  '42501', null, 'a client cannot change a pointer directly'
);
select throws_ok(
  'delete from public.read_pointers',
  '42501', null, 'a client cannot delete a pointer'
);

-- Non-participants.
select pg_temp.act_as('c');
select is_empty(
  'select 1 from public.read_pointers',
  'a non-participant cannot read the pointers'
);
select throws_ok(
  $$select public.mark_read(pg_temp.chat(), 1)$$,
  '42501', 'not a participant', 'a non-participant cannot call the function'
);
select throws_ok(
  $$select public.mark_read(gen_random_uuid(), 1)$$,
  '42501', 'not a participant',
  'an unknown conversation is rejected in the same way'
);
select is(
  (select public.unread_count(row(
    pg_temp.chat(), pg_temp.uid('a'), pg_temp.uid('b'), 6, now()
  )::public.conversations)),
  0::bigint,
  'a made-up row counts nothing for a non-participant'
);
reset role;
select is(
  (select count(*) from public.read_pointers
   where conversation_id = pg_temp.chat()),
  2::bigint,
  'a rejected call writes nothing'
);
set local role authenticated;

-- After an unfriend.
select pg_temp.act_as('a');
select is(public.unfriend(pg_temp.uid('b')), 'unfriended', 'a unfriends b');
select is(
  public.mark_read(pg_temp.chat(), 6),
  6::bigint,
  'the pointer still moves after an unfriend'
);
select pg_temp.act_as('b');
select is(
  public.mark_read(pg_temp.chat(), 6),
  6::bigint,
  'for the other person too'
);
select results_eq(
  'select last_read_seq from public.read_pointers order by user_id',
  'values (6::bigint), (6::bigint)',
  'and both pointers stay readable'
);
select is(
  pg_temp.unread(pg_temp.chat()),
  0::bigint,
  'the count is still computed'
);

reset role;
select ok(
  not has_function_privilege(
    'authenticated', 'public.notify_read_pointer_changed()', 'execute'
  ),
  'users cannot call the trigger function'
);

set local role anon;
set local request.jwt.claims = '{"role": "anon"}';
select throws_ok(
  $$select public.mark_read(null, 1)$$,
  '42501', null, 'a signed-out client cannot mark read'
);
select throws_ok(
  'select 1 from public.read_pointers',
  '42501', null, 'a signed-out client cannot read pointers'
);
select throws_ok(
  $$select public.unread_count(null::public.conversations)$$,
  '42501', null, 'a signed-out client cannot count'
);

select * from finish();
rollback;
