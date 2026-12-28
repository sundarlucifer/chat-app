-- Conversations, messages and the only way to send one (S-21; Q11, Q17, Q18,
-- Q61, Q69, Q79, PRD 3.3).
--
-- Calling contract for a send:
--   rpc send_message(p_id, p_conversation_id, p_recipient_id, p_body)
--     p_id               UUID made by the client, the same on every retry
--     p_conversation_id  UUIDv5 (Q69) in namespace
--                        6f1d8f0e-3b5a-4c7e-9a2d-1c4b8e5f7a90 of
--                        '<smaller user id>:<larger user id>', the ids in
--                        lowercase hyphenated form
--   returns the message row: a new one, or the one an earlier call with p_id
--   stored.
--
-- The only permanent rejections (Q21) are these error codes; retry anything
-- else:
--   CH001  not friends
--   CH002  invalid body: empty once trimmed, or over 4,000 code points

-- The row lock taken by incrementing `last_seq` is what makes sequence order
-- equal commit order (Q18).
create table public.conversations (
  id uuid primary key,
  lower_user_id uuid not null references public.profiles (id) on delete cascade,
  higher_user_id uuid not null references public.profiles (id) on delete cascade,
  last_seq bigint not null,
  created_at timestamptz not null default now(),
  constraint conversations_pair_key unique (lower_user_id, higher_user_id),
  constraint conversations_ordered check (lower_user_id < higher_user_id)
);

create index conversations_higher_user_id_idx
  on public.conversations (higher_user_id);

-- Immutable (Q16). `id` is the client's message ID and `created_at` the server
-- receive time.
create table public.messages (
  id uuid primary key,
  conversation_id uuid not null
    references public.conversations (id) on delete cascade,
  sender_id uuid not null references public.profiles (id) on delete cascade,
  seq bigint not null,
  body text not null
    constraint messages_body_length
      check (char_length(body) between 1 and 4000),
  created_at timestamptz not null,
  constraint messages_conversation_seq_key unique (conversation_id, seq)
);

alter table public.conversations enable row level security;
alter table public.messages enable row level security;

create policy "read own conversations" on public.conversations
  for select to authenticated
  using ((select auth.uid()) in (lower_user_id, higher_user_id));

create policy "read messages of own conversations" on public.messages
  for select to authenticated
  using (
    conversation_id in (
      select id from public.conversations
        where (select auth.uid()) in (lower_user_id, higher_user_id)
    )
  );

revoke all on public.conversations, public.messages from anon, authenticated;
grant select on public.conversations, public.messages to authenticated;
grant select, insert, update, delete
  on public.conversations, public.messages to service_role;

-- Conversation partners read each other's name and username too, so a chat
-- can be shown after an unfriend (Q79).
alter policy "read friend and request profiles" on public.profiles
  using (
    id in (
      select sender_id from public.friend_requests
        where recipient_id = (select auth.uid())
      union all
      select recipient_id from public.friend_requests
        where sender_id = (select auth.uid())
      union all
      select lower_user_id from public.friendships
        where higher_user_id = (select auth.uid())
      union all
      select higher_user_id from public.friendships
        where lower_user_id = (select auth.uid())
      union all
      select lower_user_id from public.conversations
        where higher_user_id = (select auth.uid())
      union all
      select higher_user_id from public.conversations
        where lower_user_id = (select auth.uid())
    )
  );

alter policy "read friend and request profiles" on public.profiles
  rename to "read related profiles";

-- Trims the same characters as Dart's `String.trim`.
create function public.trim_whitespace(p_text text)
returns text
language sql
immutable
set search_path = ''
as $$
  select regexp_replace(p_text, '^' || space || '+|' || space || '+$', '', 'g')
  from (
    select '[\u0009-\u000d\u0020\u0085\u00a0\u1680\u2000-\u200a'
      '\u2028\u2029\u202f\u205f\u3000\ufeff]'
  ) as characters (space)
$$;

create or replace function public.trim_profile_display_name()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.display_name := public.trim_whitespace(new.display_name);
  return new;
end
$$;

create extension if not exists "uuid-ossp" with schema extensions;

create function public.send_message(
  p_id uuid,
  p_conversation_id uuid,
  p_recipient_id uuid,
  p_body text
)
returns public.messages
language plpgsql
security definer
set search_path = ''
as $$
declare
  me constant uuid := auth.uid();
  lower_id constant uuid := least(me, p_recipient_id);
  higher_id constant uuid := greatest(me, p_recipient_id);
  content constant text := public.trim_whitespace(p_body);
  next_seq bigint;
  message public.messages;
begin
  -- Held to the end of the transaction, so that an unfriend or another copy of
  -- this send can't run in between the checks and the insert.
  perform public.lock_friend_pair(me, p_recipient_id);

  -- Before the checks: a send that was stored but whose response was lost
  -- (Q61) succeeds even if the two have unfriended since.
  select * into message
  from public.messages
  where id = p_id
    and sender_id = me
    and conversation_id = p_conversation_id;
  if found then
    return message;
  end if;

  if not exists (
    select 1 from public.friendships
    where lower_user_id = lower_id and higher_user_id = higher_id
  ) then
    raise exception using errcode = 'CH001', message = 'not friends';
  end if;
  if coalesce(char_length(content), 0) not between 1 and 4000 then
    raise exception using errcode = 'CH002', message = 'invalid message body';
  end if;
  -- A client bug, so not one of the permanent rejections.
  if p_conversation_id is distinct from extensions.uuid_generate_v5(
    '6f1d8f0e-3b5a-4c7e-9a2d-1c4b8e5f7a90',
    lower_id::text || ':' || higher_id::text
  ) then
    raise invalid_parameter_value
      using message = 'wrong conversation id for these users';
  end if;

  insert into public.conversations as c
    (id, lower_user_id, higher_user_id, last_seq)
  values (p_conversation_id, lower_id, higher_id, 1)
  on conflict (id) do update set last_seq = c.last_seq + 1
  returning c.last_seq into next_seq;

  -- `clock_timestamp`, read under the lock, so that times follow `seq`.
  insert into public.messages
    (id, conversation_id, sender_id, seq, body, created_at)
  values
    (p_id, p_conversation_id, me, next_seq, content, clock_timestamp())
  returning * into message;
  return message;
end
$$;

revoke all on function public.send_message(uuid, uuid, uuid, text)
  from public, anon;
grant execute on function public.send_message(uuid, uuid, uuid, text)
  to authenticated;
