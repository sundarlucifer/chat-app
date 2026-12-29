-- Friend requests and acceptances call the `push` Edge Function (S-37; Q14,
-- Q26, PRD 3.5).
begin;
create extension if not exists pgtap with schema extensions;

select plan(12);

create function pg_temp.uid(n text) returns uuid language sql as $$
  select ('00000000-0000-0000-0000-00000000037' || n)::uuid
$$;

create function pg_temp.act_as(n text) returns void language sql as $$
  select set_config(
    'request.jwt.claims',
    json_build_object('sub', pg_temp.uid(n), 'role', 'authenticated')::text,
    true
  )
$$;

-- `n` calls the friend action `action` on `other`, and gets its result.
create function pg_temp.act(n text, action text, other text) returns text
language plpgsql as $$
declare
  result text;
begin
  perform pg_temp.act_as(n);
  execute format('select public.%I($1)', action)
  into result using pg_temp.uid(other);
  return result;
end
$$;

insert into auth.users (id, email)
select pg_temp.uid(n), 's37-' || n || '@example.test'
from unnest(array['1', '2']) as n;
insert into public.profiles (id, username, display_name)
select pg_temp.uid(n), 's37_' || n, 'Push'
from unnest(array['1', '2']) as n;

-- A call is queued only with both secrets. An environment's own are kept: only
-- the bodies are checked here.
select vault.create_secret(value, name)
from (values
  ('http://push.test/push', 'push_function_url'),
  ('s37-secret', 'push_function_secret')
) as missing (value, name)
where not exists (
  select 1 from vault.secrets as s where s.name = missing.name
);

-- The calls about these two users queued since the last one of these. pg_net
-- sends them only after a commit, so this test calls nothing.
create function pg_temp.queued() returns setof jsonb language sql as $$
  with calls as (
    delete from net.http_request_queue
    where convert_from(body, 'utf8')::jsonb ->> 'sender_id'
      in (pg_temp.uid('1')::text, pg_temp.uid('2')::text)
    returning id, body
  )
  select convert_from(body, 'utf8')::jsonb from calls order by id
$$;

-- The one call expected: `actor` did something that `recipient` hears of.
create function pg_temp.event(type text, actor text, recipient text)
returns jsonb language sql as $$
  select jsonb_build_object(
    'type', type,
    'sender_id', pg_temp.uid(actor),
    'recipient_id', pg_temp.uid(recipient)
  )
$$;

select pg_temp.act('1', 'send_friend_request', '2');
select results_eq(
  'select * from pg_temp.queued()',
  $$select pg_temp.event('friend_request', '1', '2')$$,
  'a request pushes its recipient'
);

select pg_temp.act('1', 'send_friend_request', '2');
select is_empty(
  'select * from pg_temp.queued()',
  'a second send pushes nobody'
);

select pg_temp.act('2', 'accept_friend_request', '1');
select results_eq(
  'select * from pg_temp.queued()',
  $$select pg_temp.event('friend_accepted', '2', '1')$$,
  'an accept pushes the requester only'
);

select pg_temp.act('1', 'unfriend', '2');
select is_empty('select * from pg_temp.queued()', 'unfriend pushes nobody');

select pg_temp.act('2', 'send_friend_request', '1');
select * from pg_temp.queued();
select pg_temp.act('1', 'decline_friend_request', '2');
select is_empty('select * from pg_temp.queued()', 'decline pushes nobody');

select pg_temp.act('2', 'send_friend_request', '1');
select * from pg_temp.queued();
select pg_temp.act('2', 'cancel_friend_request', '1');
select is_empty('select * from pg_temp.queued()', 'cancel pushes nobody');

-- Crossing (Q14): 2 asked first, so 2 is told of the acceptance, and 1's send
-- is not announced as a request.
select pg_temp.act('2', 'send_friend_request', '1');
select * from pg_temp.queued();
select is(
  pg_temp.act('1', 'send_friend_request', '2'),
  'friends',
  'a crossing send makes friends'
);
select results_eq(
  'select * from pg_temp.queued()',
  $$select pg_temp.event('friend_accepted', '1', '2')$$,
  'and pushes "accepted" to the earlier requester only'
);

-- A friendship written by no signed-in user has no one who accepted it.
delete from public.friendships where lower_user_id = pg_temp.uid('1');
select set_config('request.jwt.claims', '', true);
insert into public.friendships (lower_user_id, higher_user_id)
values (pg_temp.uid('1'), pg_temp.uid('2'));
select is_empty(
  $$select * from net.http_request_queue
    where position(pg_temp.uid('1')::text in convert_from(body, 'utf8')) > 0$$,
  'a friendship added by an administrator pushes nobody'
);
delete from public.friendships where lower_user_id = pg_temp.uid('1');

-- Make the call itself fail: its owner may no longer read the Vault.
grant create on schema public to authenticated;
alter function public.call_push_function(jsonb) owner to authenticated;
select is(
  pg_temp.act('1', 'send_friend_request', '2'),
  'sent',
  'a failing call does not fail a request'
);
select is(
  pg_temp.act('2', 'accept_friend_request', '1'),
  'accepted',
  'nor an accept'
);
select is_empty('select * from pg_temp.queued()', 'with nothing queued');

select * from finish();
rollback;
