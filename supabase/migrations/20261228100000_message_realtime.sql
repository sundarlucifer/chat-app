-- Live updates for messages (Q80): each new message broadcasts to the private
-- topic of both participants, and the client refetches.

-- The payload is empty: it only says that something changed. A row written to
-- the cache from a broadcast could land above messages not yet fetched.
create function public.notify_messages_changed() returns trigger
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

revoke execute on function public.notify_messages_changed()
  from public, anon, authenticated;

create trigger notify_messages_changed
  after insert on public.messages
  for each row execute function public.notify_messages_changed();

create policy "Users receive their own message updates"
  on realtime.messages for select
  to authenticated
  using (
    realtime.messages.extension = 'broadcast'
    and (select realtime.topic()) = 'messages:' || (select auth.uid())::text
  );
