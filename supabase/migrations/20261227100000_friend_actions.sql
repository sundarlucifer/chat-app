-- Friend actions (Q12-Q14, Q53, PRD 3.2). The only client writes to
-- `friend_requests` and `friendships`.
--
-- Each function takes the pair's lock before reading, so actions on one pair
-- run one at a time and see each other's results. Without it, two crossing
-- sends would each miss the other's uncommitted request.

-- Held until the transaction ends. The same key in either order of the pair.
create function public.lock_friend_pair(p_user_id uuid, p_other_id uuid)
returns void
language sql
set search_path = ''
as $$
  select pg_advisory_xact_lock(
    hashtextextended(
      'friend_pair:' || least(p_user_id, p_other_id)::text
        || ':' || greatest(p_user_id, p_other_id)::text,
      0
    )
  )
$$;

revoke all on function public.lock_friend_pair(uuid, uuid)
  from public, anon, authenticated;

-- Returns 'sent', or 'friends' when the recipient had already asked the caller
-- (Q14). Rejections, which change nothing: 'already_sent', 'already_friends',
-- 'self', and 'not_found' for an unknown or unfinished account.
create function public.send_friend_request(p_recipient_id uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if p_recipient_id = me then
    return 'self';
  end if;
  perform public.lock_friend_pair(me, p_recipient_id);

  if not exists (
    select 1 from public.profiles where id = p_recipient_id
  ) then
    return 'not_found';
  end if;
  if exists (
    select 1 from public.friendships
    where lower_user_id = least(me, p_recipient_id)
      and higher_user_id = greatest(me, p_recipient_id)
  ) then
    return 'already_friends';
  end if;

  delete from public.friend_requests
  where sender_id = p_recipient_id and recipient_id = me;
  if found then
    insert into public.friendships (lower_user_id, higher_user_id)
    values (least(me, p_recipient_id), greatest(me, p_recipient_id));
    return 'friends';
  end if;

  insert into public.friend_requests (sender_id, recipient_id)
  values (me, p_recipient_id)
  on conflict do nothing;
  if not found then
    return 'already_sent';
  end if;
  return 'sent';
end
$$;

-- Returns 'cancelled' or 'request_gone'. Deletes only the caller's own
-- request.
create function public.cancel_friend_request(p_recipient_id uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.lock_friend_pair(auth.uid(), p_recipient_id);

  delete from public.friend_requests
  where sender_id = auth.uid() and recipient_id = p_recipient_id;
  if not found then
    return 'request_gone';
  end if;
  return 'cancelled';
end
$$;

-- Returns 'accepted' or 'request_gone'. Only a request sent to the caller.
create function public.accept_friend_request(p_sender_id uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  perform public.lock_friend_pair(me, p_sender_id);

  delete from public.friend_requests
  where sender_id = p_sender_id and recipient_id = me;
  if not found then
    return 'request_gone';
  end if;
  insert into public.friendships (lower_user_id, higher_user_id)
  values (least(me, p_sender_id), greatest(me, p_sender_id));
  return 'accepted';
end
$$;

-- Returns 'declined' or 'request_gone'. Only a request sent to the caller.
create function public.decline_friend_request(p_sender_id uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.lock_friend_pair(auth.uid(), p_sender_id);

  delete from public.friend_requests
  where sender_id = p_sender_id and recipient_id = auth.uid();
  if not found then
    return 'request_gone';
  end if;
  return 'declined';
end
$$;

-- Returns 'unfriended', or 'not_friends' when there is nothing to end.
create function public.unfriend(p_user_id uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.lock_friend_pair(auth.uid(), p_user_id);

  delete from public.friendships
  where lower_user_id = least(auth.uid(), p_user_id)
    and higher_user_id = greatest(auth.uid(), p_user_id);
  if not found then
    return 'not_friends';
  end if;
  return 'unfriended';
end
$$;

revoke all on function
  public.send_friend_request(uuid),
  public.cancel_friend_request(uuid),
  public.accept_friend_request(uuid),
  public.decline_friend_request(uuid),
  public.unfriend(uuid)
from public, anon;
grant execute on function
  public.send_friend_request(uuid),
  public.cancel_friend_request(uuid),
  public.accept_friend_request(uuid),
  public.decline_friend_request(uuid),
  public.unfriend(uuid)
to authenticated;
