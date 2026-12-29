-- A new message calls the `push` Edge Function (S-36; Q62, Q71, PRD 3.5).
--
-- Calling contract, POST with header `x-push-secret`:
--   {"type": "message", "sender_id", "recipient_id", "conversation_id",
--    "text"}
--   `sender_id` is whoever acted, `text` the whole body; the function
--   truncates it.
--
-- The URL and the secret differ per environment, so they are Vault secrets
-- named `push_function_url` and `push_function_secret` (README). Without both,
-- nothing is called.

create extension if not exists pg_net with schema extensions;

-- pg_net queues the request and sends it after the commit, so the statement
-- that causes a push never waits for it. No failure here reaches it either:
-- a push that can't be queued is dropped (Q62).
create function public.call_push_function(p_body jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  function_url text;
  secret text;
begin
  select decrypted_secret into function_url
  from vault.decrypted_secrets where name = 'push_function_url';
  select decrypted_secret into secret
  from vault.decrypted_secrets where name = 'push_function_secret';
  if function_url is null or secret is null then
    return;
  end if;

  perform net.http_post(
    url := function_url,
    body := p_body,
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-push-secret', secret
    ),
    -- Room for a cold start and the two calls to Google.
    timeout_milliseconds := 10000
  );
exception when others then
  -- The error code only: the message could quote the request.
  raise warning 'push not queued (%)', sqlstate;
end
$$;

-- Only triggers call it: a user who could would push anything to anyone.
revoke all on function public.call_push_function(jsonb)
  from public, anon, authenticated;

create function public.push_new_message()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.call_push_function(jsonb_build_object(
    'type', 'message',
    'sender_id', new.sender_id,
    'recipient_id',
      case new.sender_id
        when c.lower_user_id then c.higher_user_id
        else c.lower_user_id
      end,
    'conversation_id', new.conversation_id,
    'text', new.body
  ))
  from public.conversations as c
  where c.id = new.conversation_id;
  return null;
end
$$;

revoke all on function public.push_new_message()
  from public, anon, authenticated;

create trigger push_new_message
  after insert on public.messages
  for each row execute function public.push_new_message();
