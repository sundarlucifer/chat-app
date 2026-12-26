-- The last step of Forgot password (Q7).
--
-- The auth API's own password update signs out every other session of the
-- account, and Q7 and Q8 keep them signed in. It has no setting for that, so
-- the hash is written here.
create function public.reset_password(p_password text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Only a session that verified an emailed code within the code's lifetime.
  if not exists (
    select 1
    from jsonb_array_elements(auth.jwt() -> 'amr') as method
    where method ->> 'method' = 'otp'
      and to_timestamp((method ->> 'timestamp')::bigint)
        > now() - interval '1 hour'
  ) then
    raise insufficient_privilege
      using message = 'a recently verified code is required';
  end if;

  -- The auth API's limits: `minimum_password_length` and what bcrypt reads.
  if p_password is null
    or octet_length(p_password) < 8
    or octet_length(p_password) > 72
  then
    raise check_violation using message = 'password must be 8 to 72 bytes';
  end if;

  update auth.users
  set encrypted_password
      = extensions.crypt(p_password, extensions.gen_salt('bf', 10)),
    updated_at = now()
  where id = auth.uid();
end
$$;

revoke all on function public.reset_password(text) from public, anon;
grant execute on function public.reset_password(text) to authenticated;
