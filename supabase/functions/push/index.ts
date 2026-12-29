// Sends the push for a database event (S-36; Q62, Q71, PRD 3.5). Only the
// database calls it, with the shared secret, so `verify_jwt` is off for it.
import { createFcmClient, type FcmClient } from "./fcm.ts";
import { createHandler } from "./handler.ts";
import { createStore } from "./store.ts";

let client: FcmClient | undefined;

// Read at the first send, so that a missing key drops pushes with a log line
// instead of stopping the function from starting.
const fcm: FcmClient = {
  send(token, data) {
    const key = Deno.env.get("FCM_SERVICE_ACCOUNT");
    if (!key) throw new Error("FCM_SERVICE_ACCOUNT is not set");
    client ??= createFcmClient(parseKey(key));
    return client.send(token, data);
  },
};

// A parse error would quote the key into the log.
function parseKey(key: string) {
  try {
    return JSON.parse(key);
  } catch {
    throw new Error("FCM_SERVICE_ACCOUNT is not JSON");
  }
}

Deno.serve(createHandler({
  secret: Deno.env.get("PUSH_FUNCTION_SECRET"),
  store: createStore(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  ),
  fcm,
}));
