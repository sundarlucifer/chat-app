import { deepStrictEqual, strictEqual } from "node:assert";
import type { FcmClient, SendResult } from "./fcm.ts";
import { createHandler, truncate } from "./handler.ts";
import type { Store } from "./store.ts";

const sender = "11111111-1111-1111-1111-111111111111";
const recipient = "22222222-2222-2222-2222-222222222222";
const conversation = "33333333-3333-3333-3333-333333333333";

const message = {
  type: "message",
  sender_id: sender,
  recipient_id: recipient,
  conversation_id: conversation,
  text: "are we still on for 7?",
};

function fakeStore(
  tokens: Record<string, string> = {
    [sender]: "sender-token",
    [recipient]: "recipient-token",
  },
) {
  const deleted: [string, string][] = [];
  const store: Store = {
    pushToken: (userId) => Promise.resolve(tokens[userId]),
    displayName: (userId) =>
      Promise.resolve(userId === sender ? "Alex" : "Sam"),
    deletePushToken: (userId, token) => {
      deleted.push([userId, token]);
      return Promise.resolve();
    },
  };
  return { store, deleted };
}

function fakeFcm(result: SendResult | Error = "sent") {
  const sent: [string, Record<string, string>][] = [];
  const fcm: FcmClient = {
    send: (token, data) => {
      sent.push([token, data]);
      return result instanceof Error
        ? Promise.reject(result)
        : Promise.resolve(result);
    },
  };
  return { fcm, sent };
}

function call(
  body: unknown = message,
  { secret = "right", method = "POST" } = {},
) {
  return new Request("http://localhost/push", {
    method,
    headers: { "x-push-secret": secret },
    body: method === "GET" ? undefined : JSON.stringify(body),
  });
}

function setUp({
  secret = "right" as string | undefined,
  ...rest
}: {
  secret?: string;
  tokens?: Record<string, string>;
  result?: SendResult | Error;
} = {}) {
  const store = fakeStore(rest.tokens);
  const fcm = fakeFcm(rest.result);
  const logs: string[] = [];
  const handle = createHandler({
    secret,
    store: store.store,
    fcm: fcm.fcm,
    log: (line) => logs.push(line),
  });
  return { handle, sent: fcm.sent, deleted: store.deleted, logs };
}

Deno.test("sends the recipient, and not the sender, the message", async () => {
  const { handle, sent } = setUp();

  const response = await handle(call());

  strictEqual(response.status, 200);
  deepStrictEqual(sent, [["recipient-token", {
    type: "message",
    recipient_id: recipient,
    sender_id: sender,
    sender_name: "Alex",
    conversation_id: conversation,
    text: "are we still on for 7?",
  }]]);
});

Deno.test("does nothing for a recipient with no token", async () => {
  const { handle, sent, deleted } = setUp({
    tokens: { [sender]: "sender-token" },
  });

  const response = await handle(call());

  strictEqual(response.status, 200);
  deepStrictEqual(sent, []);
  deepStrictEqual(deleted, []);
});

for (const type of ["friend_request", "friend_accepted"]) {
  const event = { type, sender_id: sender, recipient_id: recipient };

  Deno.test(`${type} pushes the recipient, naming the actor`, async () => {
    const { handle, sent } = setUp();

    const response = await handle(call(event));

    strictEqual(response.status, 200);
    deepStrictEqual(sent, [["recipient-token", {
      type,
      recipient_id: recipient,
      sender_id: sender,
      sender_name: "Alex",
    }]]);
  });

  Deno.test(`${type} rejects an event missing a user`, async () => {
    const { handle, sent } = setUp();

    for (const field of ["sender_id", "recipient_id"]) {
      const response = await handle(call({ ...event, [field]: undefined }));

      strictEqual(response.status, 400);
    }
    deepStrictEqual(sent, []);
  });
}

Deno.test("cuts text over 100 characters and adds an ellipsis", async () => {
  const { handle, sent } = setUp();

  await handle(call({ ...message, text: "a".repeat(101) }));

  strictEqual(sent[0][1].text, `${"a".repeat(100)}…`);
});

Deno.test("keeps text of 100 characters whole", () => {
  strictEqual(truncate("a".repeat(100)), "a".repeat(100));
});

Deno.test("counts characters as code points, never splitting one", () => {
  strictEqual(truncate("😀".repeat(100)), "😀".repeat(100));
  strictEqual(truncate("😀".repeat(101)), `${"😀".repeat(100)}…`);
});

Deno.test("deletes a token that FCM reports as invalid", async () => {
  const { handle, deleted } = setUp({ result: "invalid-token" });

  const response = await handle(call());

  strictEqual(response.status, 200);
  deepStrictEqual(deleted, [[recipient, "recipient-token"]]);
});

Deno.test("drops a failed push, keeping the token", async () => {
  const { handle, sent, deleted, logs } = setUp({
    result: new Error("FCM send failed: HTTP 503"),
  });

  const response = await handle(call());

  strictEqual(response.status, 500);
  strictEqual(sent.length, 1);
  deepStrictEqual(deleted, []);
  deepStrictEqual(logs, ["push dropped: Error: FCM send failed: HTTP 503"]);
  strictEqual(await response.text(), "");
});

Deno.test("rejects a call without the secret", async () => {
  const { handle, sent } = setUp();
  const without = new Request("http://localhost/push", {
    method: "POST",
    body: JSON.stringify(message),
  });

  for (
    const request of [
      without,
      call(message, { secret: "wrong" }),
      call(message, { secret: "" }),
    ]
  ) {
    strictEqual((await handle(request)).status, 401);
  }
  deepStrictEqual(sent, []);
});

Deno.test("rejects every call while no secret is set", async () => {
  for (const secret of [undefined, ""]) {
    const { handle, sent } = setUp({ secret });

    strictEqual((await handle(call(message, { secret: "" }))).status, 401);
    deepStrictEqual(sent, []);
  }
});

Deno.test("rejects anything but a known event", async () => {
  const { handle, sent } = setUp();
  const notJson = new Request("http://localhost/push", {
    method: "POST",
    headers: { "x-push-secret": "right" },
    body: "{",
  });

  for (
    const request of [
      notJson,
      call(null),
      call({ ...message, type: "unfriend" }),
      call({ ...message, recipient_id: undefined }),
      call({ ...message, text: 1 }),
    ]
  ) {
    strictEqual((await handle(request)).status, 400);
  }
  strictEqual((await handle(call(message, { method: "GET" }))).status, 405);
  deepStrictEqual(sent, []);
});
