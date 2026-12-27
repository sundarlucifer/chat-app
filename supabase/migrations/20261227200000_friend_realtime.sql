-- Live friend updates (S-20).
--
-- Any change to a request or a friendship sends an empty broadcast to the
-- private topic `friends:<user id>` of both people, who then refetch.
-- `postgres_changes` is not used: Realtime can't filter deletes or check RLS
-- on them, and cancel, decline, accept and unfriend all delete rows.

-- The trigger arguments are the two columns that hold the people's ids.
create function public.notify_friends_changed()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  changed jsonb := to_jsonb(case when tg_op = 'DELETE' then old else new end);
  column_name text;
begin
  foreach column_name in array tg_argv loop
    perform realtime.send(
      '{}'::jsonb,
      'friends_changed',
      'friends:' || (changed ->> column_name),
      true
    );
  end loop;
  return null;
end;
$$;

revoke execute on function public.notify_friends_changed()
from public, anon, authenticated;

create trigger friend_requests_notify
after insert or update or delete on public.friend_requests
for each row execute function
public.notify_friends_changed('sender_id', 'recipient_id');

create trigger friendships_notify
after insert or update or delete on public.friendships
for each row execute function
public.notify_friends_changed('lower_user_id', 'higher_user_id');

-- Joining a private topic is checked against this. There is no insert policy,
-- so clients can't send on it.
create policy "Users receive their own friend updates"
on realtime.messages
for select
to authenticated
using (
  realtime.messages.extension = 'broadcast'
  and (select realtime.topic()) = 'friends:' || (select auth.uid())::text
);
