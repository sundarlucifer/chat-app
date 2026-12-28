-- `send_message`, conversations, messages and who can read them (S-21; Q11,
-- Q17, Q18, Q61, Q69, Q79, PRD 3.3). Concurrent sends need several
-- connections, so they are tested in test_integration/send_message_test.dart.
begin;
create extension if not exists pgtap with schema extensions;

select plan(38);

create function pg_temp.uid(n text) returns uuid language sql as $$
  select ('00000000-0000-0000-0000-00000000002' || n)::uuid
$$;

create function pg_temp.mid(n int) returns uuid language sql as $$
  select ('00000000-0000-0000-0001-' || lpad(n::text, 12, '0'))::uuid
$$;

create function pg_temp.add_user(user_id uuid, username text)
returns void language sql as $$
  insert into auth.users (id, email, encrypted_password, email_confirmed_at)
  values (user_id, user_id || '@example.test', 'hash', now());
  insert into public.profiles (id, username, display_name)
  values (user_id, username, initcap(username));
$$;

-- Makes the following statements run as a signed-in user.
create function pg_temp.act_as(n text) returns void language sql as $$
  select set_config(
    'request.jwt.claims',
    jsonb_build_object('sub', pg_temp.uid(n), 'role', 'authenticated')::text,
    true
  )
$$;

-- The conversation id (Q69) of the signed-in user and another.
create function pg_temp.conversation(other text) returns uuid
language sql as $$
  select extensions.uuid_generate_v5(
    '6f1d8f0e-3b5a-4c7e-9a2d-1c4b8e5f7a90',
    least(auth.uid(), pg_temp.uid(other))::text || ':'
      || greatest(auth.uid(), pg_temp.uid(other))::text
  )
$$;

create function pg_temp.send(recipient text, n int, body text)
returns public.messages language sql as $$
  select public.send_message(
    pg_temp.mid(n),
    pg_temp.conversation(recipient),
    pg_temp.uid(recipient),
    body
  )
$$;

-- a and b are friends, c is a stranger, d has asked a.
select pg_temp.add_user(pg_temp.uid('a'), 'msg_alice');
select pg_temp.add_user(pg_temp.uid('b'), 'msg_bob');
select pg_temp.add_user(pg_temp.uid('c'), 'msg_carol');
select pg_temp.add_user(pg_temp.uid('d'), 'msg_dan');
insert into public.friendships (lower_user_id, higher_user_id)
values (pg_temp.uid('a'), pg_temp.uid('b'));
insert into public.friend_requests (sender_id, recipient_id)
values (pg_temp.uid('d'), pg_temp.uid('a'));

set local role authenticated;
select pg_temp.act_as('a');

-- Rejections.
select throws_ok(
  $$select pg_temp.send('c', 1, 'hi')$$,
  'CH001', 'not friends', 'a send to a stranger is rejected'
);
select throws_ok(
  $$select pg_temp.send('d', 1, 'hi')$$,
  'CH001', 'not friends', 'a pending request is not a friendship'
);
select throws_ok(
  $$select pg_temp.send('a', 1, 'hi')$$,
  'CH001', 'not friends', 'a send to yourself is rejected'
);
select throws_ok(
  $$select pg_temp.send('b', 1, '')$$,
  'CH002', 'invalid message body', 'an empty message is rejected'
);
select throws_ok(
  $$select pg_temp.send('b', 1, E' \t\n\u00a0\u3000 ')$$,
  'CH002', 'invalid message body', 'a whitespace-only message is rejected'
);
select throws_ok(
  $$select pg_temp.send('b', 1, null)$$,
  'CH002', 'invalid message body', 'a missing body is rejected'
);
select throws_ok(
  $$select pg_temp.send('b', 1, repeat('a', 4001))$$,
  'CH002', 'invalid message body', 'a 4001-character message is rejected'
);
select throws_ok(
  $$select public.send_message(
    pg_temp.mid(1), pg_temp.conversation('c'), pg_temp.uid('b'), 'hi')$$,
  '22023', null, 'a conversation id of another pair is rejected'
);
select is_empty(
  'select 1 from public.conversations',
  'a rejected send creates no conversation'
);

-- The id scheme, pinned for the client (Q69).
select is(
  (pg_temp.send('b', 1, E' \n Hi \U0001F44B\nthere \t ')).conversation_id,
  '61f964b1-810d-53d3-b62a-5885faa1bd9a'::uuid,
  'the conversation id is the UUIDv5 of the sorted user ids'
);
select results_eq(
  'select sender_id, seq, body from public.messages',
  $$values (pg_temp.uid('a'), 1::bigint, E'Hi \U0001F44B\nthere')$$,
  'the body is trimmed, keeping emoji and line breaks'
);

select pg_temp.act_as('b');
select is(
  (pg_temp.send('a', 2, repeat(U&'\+01F600', 4000))).seq,
  2::bigint,
  'the other side continues the sequence, at the 4000 code point limit'
);
select pg_temp.act_as('a');
select is(
  char_length((pg_temp.send('b', 3, ' ' || repeat('a', 4000) || ' ')).body),
  4000,
  'the limit applies after trimming'
);
select results_eq(
  'select lower_user_id, higher_user_id, last_seq from public.conversations',
  $$values (pg_temp.uid('a'), pg_temp.uid('b'), 3::bigint)$$,
  'both directions share one conversation'
);
select results_eq(
  'select seq from public.messages order by created_at',
  'values (1::bigint), (2::bigint), (3::bigint)',
  'receive times follow the sequence'
);

-- A repeated client id (Q61).
select results_eq(
  $$select id, seq, body from pg_temp.send('b', 1, 'changed')$$,
  $$values (pg_temp.mid(1), 1::bigint, E'Hi \U0001F44B\nthere')$$,
  'a repeated id returns the stored message unchanged'
);
select results_eq(
  'select count(*), max(seq) from public.messages',
  'values (3::bigint, 3::bigint)',
  'a repeated id adds no message'
);
select results_eq(
  'select last_seq from public.conversations',
  'values (3::bigint)',
  'a repeated id uses no sequence number'
);
select pg_temp.act_as('b');
select throws_ok(
  $$select pg_temp.send('a', 1, 'mine now')$$,
  '23505', null, 'another user cannot reuse a message id'
);

-- Reading and writing directly.
select results_eq(
  'select count(*) from public.messages',
  'values (3::bigint)',
  'the other participant reads the messages'
);
select throws_ok(
  $$insert into public.messages
      (id, conversation_id, sender_id, seq, body, created_at)
    select pg_temp.mid(9), id, pg_temp.uid('b'), 9, 'x', now()
    from public.conversations$$,
  '42501', null, 'a client cannot insert a message directly'
);
select throws_ok(
  $$update public.messages set body = 'edited'$$,
  '42501', null, 'a client cannot edit a message'
);
select throws_ok(
  'delete from public.messages',
  '42501', null, 'a client cannot delete a message'
);
select throws_ok(
  $$insert into public.conversations
      (id, lower_user_id, higher_user_id, last_seq)
    values (gen_random_uuid(), pg_temp.uid('b'), pg_temp.uid('c'), 0)$$,
  '42501', null, 'a client cannot insert a conversation directly'
);
select throws_ok(
  'update public.conversations set last_seq = 0',
  '42501', null, 'a client cannot change the counter'
);
select throws_ok(
  'delete from public.conversations',
  '42501', null, 'a client cannot delete a conversation'
);

select pg_temp.act_as('c');
select is_empty(
  'select 1 from public.conversations',
  'another user cannot read the conversation'
);
select is_empty(
  'select 1 from public.messages',
  'another user cannot read the messages'
);
select throws_ok(
  $$select public.send_message(
    pg_temp.mid(1), '61f964b1-810d-53d3-b62a-5885faa1bd9a',
    pg_temp.uid('b'), 'hi')$$,
  'CH001', 'not friends', 'another user cannot fetch a message by its id'
);

-- After an unfriend (Q21, Q79).
select pg_temp.act_as('a');
select is(public.unfriend(pg_temp.uid('b')), 'unfriended', 'a unfriends b');
select throws_ok(
  $$select pg_temp.send('b', 4, 'still there?')$$,
  'CH001', 'not friends', 'a send after an unfriend is rejected'
);
select is(
  (pg_temp.send('b', 3, 'retry')).seq,
  3::bigint,
  'a retry of a stored message still succeeds after an unfriend'
);
select results_eq(
  'select count(*) from public.messages',
  'values (3::bigint)',
  'history stays readable after an unfriend'
);
select results_eq(
  $$select username, display_name from public.profiles
    where id = pg_temp.uid('b')$$,
  $$values ('msg_bob', 'Msg_bob')$$,
  'a conversation partner stays readable after an unfriend'
);
select pg_temp.act_as('b');
select results_eq(
  $$select username from public.profiles where id = pg_temp.uid('a')$$,
  $$values ('msg_alice')$$,
  'in both directions'
);
select pg_temp.act_as('c');
select results_eq(
  'select username from public.profiles',
  $$values ('msg_carol')$$,
  'a user with no conversation, friendship or request reads only themselves'
);

set local role anon;
set local request.jwt.claims = '{"role": "anon"}';
select throws_ok(
  $$select public.send_message(null, null, null, 'hi')$$,
  '42501', null, 'a signed-out client cannot send'
);
select throws_ok(
  'select 1 from public.messages',
  '42501', null, 'a signed-out client cannot read messages'
);

select * from finish();
rollback;
