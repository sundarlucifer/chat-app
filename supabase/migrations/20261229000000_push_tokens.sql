-- Push tokens (S-35; Q8, Q29, Q64, PRD 3.5).
--
-- Calling contract:
--   rpc register_push_token(p_token text)
--     Makes `p_token` the caller's one token, replacing any earlier one and
--     taking it from any other user.
--   rpc remove_push_token(p_token text)
--     Removes the caller's token only if it is `p_token`.
-- Signed-in users have no access to the table itself. The sender of pushes
-- reads it, and deletes dead tokens, as `service_role`.

create table public.push_tokens (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  token text not null
    constraint push_tokens_token_key unique
    constraint push_tokens_token_not_empty check (token <> '')
);

alter table public.push_tokens enable row level security;

revoke all on public.push_tokens from anon, authenticated;
grant select, insert, update, delete on public.push_tokens to service_role;

create function public.register_push_token(p_token text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me constant uuid := auth.uid();
begin
  -- Two accounts registering one token at once take turns, so that the later
  -- one sees, and removes, the row of the earlier one.
  perform pg_advisory_xact_lock(hashtextextended(p_token, 0));
  delete from public.push_tokens where token = p_token and user_id <> me;
  insert into public.push_tokens (user_id, token)
  values (me, p_token)
  on conflict (user_id) do update set token = excluded.token;
end
$$;

create function public.remove_push_token(p_token text)
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.push_tokens
  where user_id = auth.uid() and token = p_token
$$;

revoke all on function public.register_push_token(text) from public, anon;
grant execute on function public.register_push_token(text) to authenticated;
revoke all on function public.remove_push_token(text) from public, anon;
grant execute on function public.remove_push_token(text) to authenticated;
