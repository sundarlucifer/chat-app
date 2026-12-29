import { deepStrictEqual, rejects, strictEqual } from "node:assert";
import { createStore } from "./store.ts";

function fakeRest(response: () => Response) {
  const calls: { url: URL; method: string; headers: Headers }[] = [];
  const fetch = (input: string | URL | Request, init?: RequestInit) => {
    calls.push({
      url: new URL(String(input)),
      method: init?.method ?? "GET",
      headers: new Headers(init?.headers),
    });
    return Promise.resolve(response());
  };
  const store = createStore(
    "http://rest.test",
    "service-key",
    fetch as typeof globalThis.fetch,
  );
  return { store, calls };
}

Deno.test("reads a user's token as the service role", async () => {
  const { store, calls } = fakeRest(() => Response.json([{ token: "abc" }]));

  strictEqual(await store.pushToken("user-1"), "abc");

  const [{ url, headers }] = calls;
  strictEqual(url.pathname, "/rest/v1/push_tokens");
  deepStrictEqual(Object.fromEntries(url.searchParams), {
    select: "token",
    user_id: "eq.user-1",
  });
  strictEqual(headers.get("apikey"), "service-key");
  strictEqual(headers.get("authorization"), "Bearer service-key");
});

Deno.test("has no token for a user without a row", async () => {
  const { store } = fakeRest(() => Response.json([]));

  strictEqual(await store.pushToken("user-1"), undefined);
});

Deno.test("reads a user's display name", async () => {
  const { store, calls } = fakeRest(() =>
    Response.json([{ display_name: "Alex" }])
  );

  strictEqual(await store.displayName("user-1"), "Alex");
  strictEqual(calls[0].url.pathname, "/rest/v1/profiles");
  strictEqual(calls[0].url.searchParams.get("id"), "eq.user-1");
});

Deno.test("deletes only that token of that user", async () => {
  const { store, calls } = fakeRest(() => new Response(null, { status: 204 }));

  await store.deletePushToken("user-1", "a&b=c");

  const [{ url, method }] = calls;
  strictEqual(method, "DELETE");
  strictEqual(url.pathname, "/rest/v1/push_tokens");
  deepStrictEqual(Object.fromEntries(url.searchParams), {
    user_id: "eq.user-1",
    token: "eq.a&b=c",
  });
});

Deno.test("throws when the database refuses", async () => {
  const { store } = fakeRest(() => new Response("no", { status: 401 }));

  await rejects(store.pushToken("user-1"), /HTTP 401/);
});
