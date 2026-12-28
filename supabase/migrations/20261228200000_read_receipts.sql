-- Read pointers and unread counts (S-31; Q66, Q70, PRD 3.6).
--
-- Calling contract:
--   rpc mark_read(p_conversation_id uuid, p_seq bigint)
--     Moves the caller's pointer up to `p_seq`, capped at the conversation's
--     highest sequence number; it never moves down. Returns the pointer.
--     Errors: 42501 not a participant, 22023 a null or negative `p_seq`.
--   select unread_count from conversations
--     The other person's messages above the caller's pointer.
--   select from read_pointers
--     Both pointers of the caller's conversations. No row means nothing read.

create table public.read_pointers (
  conversation_id uuid not null
    references public.conversations (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  last_read_seq bigint not null
    constraint read_pointers_not_negative check (last_read_seq >= 0),
  primary key (conversation_id, user_id)
);

alter table public.read_pointers enable row level security;

create policy "read pointers of own conversations" on public.read_pointers
  for select to authenticated
  using (
    conversation_id in (
      select id from public.conversations
        where (select auth.uid()) in (lower_user_id, higher_user_id)
    )
  );

revoke all on public.read_pointers from anon, authenticated;
grant select on public.read_pointers to authenticated;
grant select, insert, update, delete on public.read_pointers to service_role;

-- Friendship is not checked: history stays readable after an unfriend.
create function public.mark_read(p_conversation_id uuid, p_seq bigint)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  me constant uuid := auth.uid();
  max_seq bigint;
  pointer bigint;
begin
  select last_seq into max_seq
  from public.conversations
  where id = p_conversation_id and me in (lower_user_id, higher_user_id);
  if not found then
    raise insufficient_privilege using message = 'not a participant';
  end if;
  -- `least` ignores nulls, so a null would mark everything read.
  if p_seq is null or p_seq < 0 then
    raise invalid_parameter_value using message = 'invalid sequence number';
  end if;

  -- A row that would not move is left alone, so it is not announced.
  insert into public.read_pointers as p
    (conversation_id, user_id, last_read_seq)
  values (p_conversation_id, me, least(p_seq, max_seq))
  on conflict (conversation_id, user_id) do update
    set last_read_seq = excluded.last_read_seq
    where p.last_read_seq < excluded.last_read_seq;

  select last_read_seq into pointer
  from public.read_pointers
  where conversation_id = p_conversation_id and user_id = me;
  return pointer;
end
$$;

revoke all on function public.mark_read(uuid, bigint) from public, anon;
grant execute on function public.mark_read(uuid, bigint) to authenticated;

-- A computed field of `conversations`, so that the catch-up fetch gets it with
-- each chat. It runs as the caller: row level security limits what it counts.
create function public.unread_count(public.conversations)
returns bigint
language sql
stable
set search_path = ''
as $$
  select count(*)
  from public.messages
  where conversation_id = $1.id
    and sender_id <> (select auth.uid())
    and seq > coalesce(
      (
        select last_read_seq from public.read_pointers
        where conversation_id = $1.id and user_id = (select auth.uid())
      ),
      0
    )
$$;

revoke all on function public.unread_count(public.conversations)
  from public, anon;
grant execute on function public.unread_count(public.conversations)
  to authenticated;

-- A moved pointer tells both people (Q80): the other one for "Seen", and the
-- reader's other devices for the unread count. It is the message broadcast,
-- which the client answers by refetching its chats.
create function public.notify_read_pointer_changed() returns trigger
language plpgsql
security definer set search_path = ''
as $$
declare
  participant uuid;
begin
  for participant in
    select unnest(array[lower_user_id, higher_user_id])
    from public.conversations
    where id = new.conversation_id
  loop
    perform realtime.send(
      '{}'::jsonb, 'messages_changed', 'messages:' || participant, true
    );
  end loop;
  return null;
end;
$$;

revoke execute on function public.notify_read_pointer_changed()
  from public, anon, authenticated;

create trigger notify_read_pointer_changed
  after insert or update on public.read_pointers
  for each row execute function public.notify_read_pointer_changed();
