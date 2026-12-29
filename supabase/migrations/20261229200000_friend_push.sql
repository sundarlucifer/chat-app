-- Friend requests and acceptances call the `push` Edge Function (S-37; Q14,
-- Q26, PRD 3.5). Declines, cancels and unfriending push nobody: they only
-- delete, and nothing here fires on a delete.
--
-- Adds two event types to the calling contract (see the message_push
-- migration), each with only:
--   {"type": "friend_request" | "friend_accepted", "sender_id",
--    "recipient_id"}
--   `sender_id` is whoever acted: the requester, or the accepter.

create function public.push_friend_request()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.call_push_function(jsonb_build_object(
    'type', 'friend_request',
    'sender_id', new.sender_id,
    'recipient_id', new.recipient_id
  ));
  return null;
end
$$;

-- A crossing send (Q14) inserts no request, only the friendship, so it pushes
-- "accepted" and not "request received".
create trigger push_friend_request
  after insert on public.friend_requests
  for each row execute function public.push_friend_request();

-- The signed-in user who caused the friendship accepted, either way; the other
-- one of the pair had asked. A row written without one of the pair signed in,
-- as by an administrator, was accepted by nobody.
create function public.push_friend_accepted()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me in (new.lower_user_id, new.higher_user_id) then
    perform public.call_push_function(jsonb_build_object(
      'type', 'friend_accepted',
      'sender_id', me,
      'recipient_id',
        case me
          when new.lower_user_id then new.higher_user_id
          else new.lower_user_id
        end
    ));
  end if;
  return null;
end
$$;

revoke all on function
  public.push_friend_request(),
  public.push_friend_accepted()
from public, anon, authenticated;

create trigger push_friend_accepted
  after insert on public.friendships
  for each row execute function public.push_friend_accepted();
