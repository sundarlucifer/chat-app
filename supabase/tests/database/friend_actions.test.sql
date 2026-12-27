-- Send, cancel, accept, decline and unfriend (Q12-Q14, Q53, PRD 3.2).
-- Simultaneous sends need two connections, so they are tested in
-- test_integration/friend_actions_test.dart.
begin;
create extension if not exists pgtap with schema extensions;

select plan(41);

-- A verified account, finished unless `username` is null.
create function pg_temp.add_user(user_id uuid, username text default null)
returns void language sql as $$
  insert into auth.users (id, email, encrypted_password, email_confirmed_at)
  values (user_id, user_id || '@example.test', 'hash', now());
  insert into public.profiles (id, username, display_name)
  select user_id, username, initcap(username) where username is not null;
$$;

create function pg_temp.uid(n text) returns uuid language sql as $$
  select ('00000000-0000-0000-0000-00000000001' || n)::uuid
$$;

-- Makes the following statements run as a signed-in user.
create function pg_temp.act_as(n text) returns void language sql as $$
  select set_config(
    'request.jwt.claims',
    jsonb_build_object('sub', pg_temp.uid(n), 'role', 'authenticated')::text,
    true
  )
$$;

-- Every request and friendship between these accounts, as their initials.
create function pg_temp.relations() returns text[]
language sql security definer as $$
  select coalesce(array_agg(relation order by relation), '{}')
  from (
    select 'request ' || right(sender_id::text, 1) || '>'
      || right(recipient_id::text, 1) as relation
    from public.friend_requests
    where sender_id::text like '00000000-0000-0000-0000-00000000001_'
    union all
    select 'friends ' || right(lower_user_id::text, 1) || '+'
      || right(higher_user_id::text, 1)
    from public.friendships
    where lower_user_id::text like '00000000-0000-0000-0000-00000000001_'
  ) as r
$$;

select pg_temp.add_user(pg_temp.uid('a'), 'act_alice');
select pg_temp.add_user(pg_temp.uid('b'), 'act_bob');
select pg_temp.add_user(pg_temp.uid('c'), 'act_carol');
select pg_temp.add_user(pg_temp.uid('f'));

set local role authenticated;
select pg_temp.act_as('a');

-- Send.
select is(
  public.send_friend_request(pg_temp.uid('b')), 'sent', 'a request is sent'
);
select is(
  public.send_friend_request(pg_temp.uid('b')), 'already_sent',
  'a duplicate is rejected'
);
select is(
  public.send_friend_request(pg_temp.uid('a')), 'self',
  'a request to yourself is rejected'
);
select is(
  public.send_friend_request(pg_temp.uid('f')), 'not_found',
  'an unfinished target is rejected'
);
select is(
  public.send_friend_request(pg_temp.uid('e')), 'not_found',
  'an unknown target is rejected'
);
select is(
  public.send_friend_request(null), 'not_found', 'no target is rejected'
);
select is(
  pg_temp.relations(), '{"request a>b"}',
  'one pending request, and nothing from the rejected sends'
);

-- Only the recipient accepts or declines, and only the sender cancels.
select is(
  public.accept_friend_request(pg_temp.uid('b')), 'request_gone',
  'the sender cannot accept'
);
select is(
  public.decline_friend_request(pg_temp.uid('b')), 'request_gone',
  'the sender cannot decline'
);
select pg_temp.act_as('b');
select is(
  public.cancel_friend_request(pg_temp.uid('a')), 'request_gone',
  'the recipient cannot cancel'
);
select pg_temp.act_as('c');
select is(
  public.accept_friend_request(pg_temp.uid('a')), 'request_gone',
  'another user cannot accept'
);
select is(
  public.decline_friend_request(pg_temp.uid('a')), 'request_gone',
  'another user cannot decline'
);
select is(
  public.cancel_friend_request(pg_temp.uid('b')), 'request_gone',
  'another user cannot cancel'
);
select is(pg_temp.relations(), '{"request a>b"}', 'the request is untouched');

-- Cancel, then request again.
select pg_temp.act_as('a');
select is(
  public.cancel_friend_request(pg_temp.uid('b')), 'cancelled', 'cancel'
);
select is(pg_temp.relations(), '{}', 'cancel only deletes');
select is(
  public.cancel_friend_request(pg_temp.uid('b')), 'request_gone',
  'cancelling a missing request'
);
select is(
  public.send_friend_request(pg_temp.uid('b')), 'sent',
  'a request can be sent again after a cancel'
);

-- Decline, then request again.
select pg_temp.act_as('b');
select is(
  public.decline_friend_request(pg_temp.uid('a')), 'declined', 'decline'
);
select is(pg_temp.relations(), '{}', 'decline only deletes');
select is(
  public.decline_friend_request(pg_temp.uid('a')), 'request_gone',
  'declining a missing request'
);
select is(
  public.accept_friend_request(pg_temp.uid('a')), 'request_gone',
  'accepting a missing request'
);
select is(pg_temp.relations(), '{}', 'and no friendship comes of it');
select pg_temp.act_as('a');
select is(
  public.send_friend_request(pg_temp.uid('b')), 'sent',
  'a request can be sent again after a decline'
);

-- Accept.
select pg_temp.act_as('b');
select is(
  public.accept_friend_request(pg_temp.uid('a')), 'accepted', 'accept'
);
select is(
  pg_temp.relations(), '{"friends a+b"}',
  'accept makes the friendship and removes the request'
);
select is(
  public.send_friend_request(pg_temp.uid('a')), 'already_friends',
  'a friend cannot be sent a request'
);

-- Unfriend, then request again.
select pg_temp.act_as('c');
select is(
  public.unfriend(pg_temp.uid('a')), 'not_friends',
  'another user cannot end a friendship'
);
select pg_temp.act_as('b');
select is(public.unfriend(pg_temp.uid('a')), 'unfriended', 'unfriend');
select is(
  public.unfriend(pg_temp.uid('a')), 'not_friends', 'unfriending twice'
);
select is(
  public.send_friend_request(pg_temp.uid('a')), 'sent',
  'a request can be sent again after an unfriend'
);

-- Crossing requests (Q14): Bob has asked Alice.
select pg_temp.act_as('a');
select is(
  public.send_friend_request(pg_temp.uid('b')), 'friends',
  'sending to someone who asked makes them friends'
);
select is(
  pg_temp.relations(), '{"friends a+b"}',
  'and removes both requests'
);

-- The same from the friend with the lower id.
select is(
  public.send_friend_request(pg_temp.uid('b')), 'already_friends',
  'the lower-id friend cannot send a request either'
);
select is(
  public.unfriend(pg_temp.uid('b')), 'unfriended',
  'the lower-id friend can unfriend'
);
select pg_temp.act_as('b');
select is(
  public.send_friend_request(pg_temp.uid('a')), 'sent',
  'the higher-id user sends'
);
select pg_temp.act_as('a');
select is(
  public.accept_friend_request(pg_temp.uid('b')), 'accepted',
  'the lower-id recipient accepts'
);
select is(
  pg_temp.relations(), '{"friends a+b"}',
  'and the pair is stored in order'
);

select throws_ok(
  $$select public.lock_friend_pair(pg_temp.uid('a'), pg_temp.uid('b'))$$,
  '42501', null, 'a client cannot take the pair lock'
);

set local role anon;
set local request.jwt.claims = '{"role": "anon"}';

select throws_ok(
  $$select public.send_friend_request(pg_temp.uid('a'))$$,
  '42501', null, 'a signed-out client cannot send'
);
select results_eq(
  $$select bool_or(has_function_privilege('anon', f, 'execute'))
    from unnest(array[
      'public.send_friend_request(uuid)',
      'public.cancel_friend_request(uuid)',
      'public.accept_friend_request(uuid)',
      'public.decline_friend_request(uuid)',
      'public.unfriend(uuid)'
    ]) as f$$,
  $$values (false)$$,
  'a signed-out client can call no friend action'
);

select * from finish();
rollback;
