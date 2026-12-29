import type { FcmClient } from "./fcm.ts";
import type { Store } from "./store.ts";

/** The body a database trigger sends (see the message_push migration). */
interface MessageEvent {
  type: "message";
  sender_id: string;
  recipient_id: string;
  conversation_id: string;
  text: string;
}

const maxTextLength = 100;

/** Cuts to 100 code points, as the database counts, plus an ellipsis (Q63). */
export function truncate(text: string): string {
  const characters = Array.from(text);
  return characters.length > maxTextLength
    ? `${characters.slice(0, maxTextLength).join("")}…`
    : text;
}

export function createHandler(
  { secret, store, fcm, log = console.error }: {
    /** Every call is rejected while this is unset or empty. */
    secret: string | undefined;
    store: Store;
    fcm: FcmClient;
    /** Never given message text, tokens or secrets (PRD 4.3). */
    log?: (line: string) => void;
  },
): (request: Request) => Promise<Response> {
  async function push(event: MessageEvent): Promise<void> {
    const token = await store.pushToken(event.recipient_id);
    if (token === undefined) return;
    const result = await fcm.send(token, {
      type: event.type,
      recipient_id: event.recipient_id,
      sender_id: event.sender_id,
      sender_name: await store.displayName(event.sender_id) ?? "",
      conversation_id: event.conversation_id,
      text: truncate(event.text),
    });
    if (result === "invalid-token") {
      await store.deletePushToken(event.recipient_id, token);
    }
  }

  return async (request) => {
    const reply = (status: number) => new Response(null, { status });
    if (!secret || request.headers.get("x-push-secret") !== secret) {
      return reply(401);
    }
    if (request.method !== "POST") return reply(405);
    const event = await request.json().catch(() => undefined);
    if (!isMessageEvent(event)) return reply(400);
    try {
      await push(event);
    } catch (error) {
      // Dropped: there is no retry (Q62).
      log(`push dropped: ${error}`);
      return reply(500);
    }
    return reply(200);
  };
}

function isMessageEvent(event: unknown): event is MessageEvent {
  const fields = event as Record<string, unknown> | null | undefined;
  return fields?.type === "message" &&
    ["sender_id", "recipient_id", "conversation_id", "text"].every(
      (name) => typeof fields[name] === "string",
    );
}
