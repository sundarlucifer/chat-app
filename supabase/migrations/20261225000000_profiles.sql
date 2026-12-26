-- Profiles and the server side of signup (Q9, Q44, Q73).
--
-- Calling contract for signup, which verifies the email first:
--   1. rpc is_email_registered(p_email). If true, route to Login and stop.
--   2. auth signInWithOtp (creating the user); verifyOtp with type email.
--      "Resend" is signInWithOtp again.
--   3. A session with no profile row is an unfinished signup: collect the
--      details, then auth updateUser(password), where `same_password` means a
--      retry already set it, then
--      rpc complete_profile(p_username, p_display_name), which returns
--      'created' | 'already_set_up' | 'username_taken'.
-- A profile therefore implies a verified email and a chosen password.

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

-- A user sees and edits only their own row, so nobody can list accounts.
-- Unfinished signups have no row at all. Search (Q10) needs its own function.
create policy "read own profile" on public.profiles
  for select to authenticated
  using (id = (select auth.uid()));

create policy "update own profile" on public.profiles
  for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- The column grant is what keeps the username permanent. Rows are created
-- only by `complete_profile` and deleted only with the auth user.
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

-- Anyone can call auth signUp with someone else's address and a password of
-- their own. GoTrue drops that password on some ways of verifying the address
-- but keeps it when a signup code is used, so drop it on all of them. This
-- also removes the random password GoTrue stores for a new OTP user, which
-- lets `complete_profile` require a chosen one.
-- `confirmation_sent_at` is null for accounts an admin creates as confirmed.
create function public.discard_unverified_password()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.encrypted_password := null;
  return new;
end
$$;

create trigger discard_unverified_password
  before update on auth.users
  for each row
  when (
    old.email_confirmed_at is null
    and new.email_confirmed_at is not null
    and old.confirmation_sent_at is not null
  )
  execute function public.discard_unverified_password();

-- Callable signed out. That it reveals which emails have accounts is
-- accepted (Q44).
create function public.is_email_registered(p_email text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from auth.users u
    join public.profiles p on p.id = u.id
    where u.email = lower(p_email)
      and not u.is_sso_user
  )
$$;

-- The last step of signup. The username is reserved here and not before.
create function public.complete_profile(p_username text, p_display_name text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  user_id constant uuid := auth.uid();
begin
  if not exists (
    select 1 from auth.users
    where id = user_id
      and email_confirmed_at is not null
      and coalesce(encrypted_password, '') <> ''
  ) then
    raise insufficient_privilege
      using message = 'a verified email and a password are required';
  end if;

  -- Covers both a taken username and a profile that already exists.
  insert into public.profiles (id, username, display_name)
  values (user_id, lower(p_username), p_display_name)
  on conflict do nothing;

  if found then
    return 'created';
  end if;
  if exists (select 1 from public.profiles where id = user_id) then
    return 'already_set_up';
  end if;
  return 'username_taken';
end
$$;

revoke all on function public.is_email_registered(text) from public;
grant execute on function public.is_email_registered(text)
  to anon, authenticated;

revoke all on function public.complete_profile(text, text) from public, anon;
grant execute on function public.complete_profile(text, text)
  to authenticated;
