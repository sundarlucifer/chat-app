-- Profiles and the server side of signup (Q9, Q44).
--
-- Calling contract for signup:
--   1. rpc prepare_signup(p_email, p_username) returns
--        'already_registered' | 'username_taken' | 'ready'.
--   2. Only on 'ready': auth signUp with the metadata
--        {"username": ..., "display_name": ...}.
-- Step 1 exists because GoTrue answers a repeated signup for an unverified
-- email with 200 and a new code, but keeps the old password and metadata.

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  username text not null
    constraint profiles_username_key unique
    constraint profiles_username_format
      check (username ~ '^[a-z0-9_]{3,20}$'),
  display_name text not null
    constraint profiles_display_name_length
      check (char_length(display_name) between 1 and 30)
);

alter table public.profiles enable row level security;

-- A user sees and edits only their own row, so nobody can list accounts and
-- unverified accounts are invisible. Search (Q10) needs its own function.
create policy "read own profile" on public.profiles
  for select to authenticated
  using (id = (select auth.uid()));

create policy "update own profile" on public.profiles
  for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- The column grant is what keeps the username permanent. Rows are created
-- and deleted only with the auth user.
revoke all on public.profiles from anon, authenticated;
grant select on public.profiles to authenticated;
grant update (display_name) on public.profiles to authenticated;
grant select, insert, update, delete on public.profiles to service_role;

-- Trims the same characters as Dart's `String.trim`, before the length check.
create function public.trim_profile_display_name()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  space constant text :=
    '[\u0009-\u000d\u0020\u0085\u00a0\u1680\u2000-\u200a'
    '\u2028\u2029\u202f\u205f\u3000\ufeff]';
begin
  new.display_name := regexp_replace(
    new.display_name, '^' || space || '+|' || space || '+$', '', 'g'
  );
  return new;
end
$$;

create trigger trim_display_name
  before insert or update of display_name on public.profiles
  for each row execute function public.trim_profile_display_name();

-- Creates the profile in the signup's transaction, so an invalid or taken
-- username leaves no auth user behind.
create function public.create_profile_for_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, username, display_name)
  values (
    new.id,
    lower(new.raw_user_meta_data ->> 'username'),
    new.raw_user_meta_data ->> 'display_name'
  );
  return new;
end
$$;

create trigger create_profile
  after insert on auth.users
  for each row execute function public.create_profile_for_new_user();

-- Callable signed out. It deletes only an unverified account with the given
-- email, which anyone can already replace by signing up with that email (Q9).
-- That it reveals which emails are registered is accepted (Q44).
create function public.prepare_signup(p_email text, p_username text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  signup_email constant text := lower(p_email);
begin
  if exists (
    select 1 from auth.users
    where email = signup_email
      and not is_sso_user
      and email_confirmed_at is not null
  ) then
    return 'already_registered';
  end if;

  if exists (
    select 1
    from public.profiles p
    join auth.users u on u.id = p.id
    where p.username = lower(p_username)
      and u.email is distinct from signup_email
  ) then
    return 'username_taken';
  end if;

  delete from auth.users
  where email = signup_email
    and not is_sso_user
    and email_confirmed_at is null;

  return 'ready';
end
$$;

revoke all on function public.prepare_signup(text, text) from public;
grant execute on function public.prepare_signup(text, text)
  to anon, authenticated;
