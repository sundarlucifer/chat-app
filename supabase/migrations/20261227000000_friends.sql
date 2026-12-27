-- Friend requests, friendships and username search (Q10, Q13, Q52).
--
-- Clients only read these tables. Rows are written by server-side functions.
-- Both tables reference profiles, so an unfinished account (Q73) can have
-- neither a request nor a friendship.

-- One pending request per sender-recipient pair (Q13).
create table public.friend_requests (
  sender_id uuid not null references public.profiles (id) on delete cascade,
  recipient_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (sender_id, recipient_id),
  constraint friend_requests_not_self check (sender_id <> recipient_id)
);

create index friend_requests_recipient_id_idx
  on public.friend_requests (recipient_id);

-- One row per pair of friends, with the smaller id first.
create table public.friendships (
  lower_user_id uuid not null references public.profiles (id) on delete cascade,
  higher_user_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (lower_user_id, higher_user_id),
  constraint friendships_ordered check (lower_user_id < higher_user_id)
);

create index friendships_higher_user_id_idx
  on public.friendships (higher_user_id);

alter table public.friend_requests enable row level security;
alter table public.friendships enable row level security;

create policy "read own friend requests" on public.friend_requests
  for select to authenticated
  using ((select auth.uid()) in (sender_id, recipient_id));

create policy "read own friendships" on public.friendships
  for select to authenticated
  using ((select auth.uid()) in (lower_user_id, higher_user_id));

revoke all on public.friend_requests, public.friendships
  from anon, authenticated;
grant select on public.friend_requests, public.friendships to authenticated;
grant select, insert, update, delete
  on public.friend_requests, public.friendships to service_role;

-- Adds to "read own profile": the name and username of friends and of the
-- other side of a pending request. A query for the caller's own profile must
-- therefore filter by id.
create policy "read friend and request profiles" on public.profiles
  for select to authenticated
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
    )
  );

-- The only way to find a stranger (Q10): the whole username, in any case.
-- Always returns one row. `relation` is 'none', 'self', 'friends', 'outgoing',
-- 'incoming' or 'not_found', and the other columns are null when not found.
create function public.search_user(p_username text)
returns table (relation text, id uuid, username text, display_name text)
language sql
stable
security definer
set search_path = ''
as $$
  select
    case
      when p.id is null then 'not_found'
      when p.id = auth.uid() then 'self'
      when exists (
        select 1 from public.friendships f
        where f.lower_user_id = least(p.id, auth.uid())
          and f.higher_user_id = greatest(p.id, auth.uid())
      ) then 'friends'
      when exists (
        select 1 from public.friend_requests r
        where r.sender_id = auth.uid() and r.recipient_id = p.id
      ) then 'outgoing'
      when exists (
        select 1 from public.friend_requests r
        where r.sender_id = p.id and r.recipient_id = auth.uid()
      ) then 'incoming'
      else 'none'
    end,
    p.id,
    p.username,
    p.display_name
  from (select lower(p_username)) as query (name)
  left join public.profiles p on p.username = query.name
$$;

revoke all on function public.search_user(text) from public, anon;
grant execute on function public.search_user(text) to authenticated;
