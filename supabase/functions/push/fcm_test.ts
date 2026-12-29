import { deepStrictEqual, rejects, strictEqual } from "node:assert";
import { createFcmClient, type ServiceAccount } from "./fcm.ts";

async function serviceAccount(): Promise<[ServiceAccount, CryptoKey]> {
  const pair = await crypto.subtle.generateKey(
    {
      name: "RSASSA-PKCS1-v1_5",
      modulusLength: 2048,
      publicExponent: new Uint8Array([1, 0, 1]),
      hash: "SHA-256",
    },
    true,
    ["sign", "verify"],
  );
  const der = await crypto.subtle.exportKey("pkcs8", pair.privateKey);
  const base64 = btoa(String.fromCharCode(...new Uint8Array(der)));
  const account = {
    project_id: "demo-project",
    client_email: "push@demo-project.example",
    private_key:
      `-----BEGIN PRIVATE KEY-----\n${base64}\n-----END PRIVATE KEY-----\n`,
    token_uri: "https://oauth.example/token",
  };
  return [account, pair.publicKey];
}

interface Call {
  url: string;
  init: RequestInit;
}

/** Answers token requests itself, and each send with the next of `sends`. */
function fakeGoogle(...sends: Response[]) {
  const calls: Call[] = [];
  let tokens = 0;
  const fetch = (input: string | URL | Request, init?: RequestInit) => {
    const url = String(input);
    calls.push({ url, init: init! });
    if (url === "https://oauth.example/token") {
      tokens++;
      return Promise.resolve(
        Response.json({ access_token: `access-${tokens}`, expires_in: 3600 }),
      );
    }
    return Promise.resolve(sends.shift() ?? Response.json({ name: "sent" }));
  };
  return { calls, fetch: fetch as typeof globalThis.fetch };
}

const decode = (part: string) =>
  Uint8Array.from(
    atob(part.replaceAll("-", "+").replaceAll("_", "/")),
    (c) => c.charCodeAt(0),
  );

const json = (part: string) =>
  JSON.parse(new TextDecoder().decode(decode(part)));

function fcmError(status: number, error: Record<string, unknown>) {
  return Response.json({ error: { code: status, ...error } }, { status });
}

const unregistered = () =>
  fcmError(404, {
    status: "NOT_FOUND",
    details: [{
      "@type": "type.googleapis.com/google.firebase.fcm.v1.FcmError",
      errorCode: "UNREGISTERED",
    }],
  });

Deno.test("sends one high-priority data-only message", async () => {
  const [account] = await serviceAccount();
  const google = fakeGoogle();
  const client = createFcmClient(account, { fetch: google.fetch });

  strictEqual(await client.send("device-token", { type: "message" }), "sent");

  const send = google.calls[1];
  strictEqual(
    send.url,
    "https://fcm.googleapis.com/v1/projects/demo-project/messages:send",
  );
  strictEqual(
    new Headers(send.init.headers).get("authorization"),
    "Bearer access-1",
  );
  deepStrictEqual(JSON.parse(send.init.body as string), {
    message: {
      token: "device-token",
      data: { type: "message" },
      android: { priority: "HIGH" },
    },
  });
});

Deno.test("asks for a token with a signed service account JWT", async () => {
  const [account, publicKey] = await serviceAccount();
  const google = fakeGoogle();
  const client = createFcmClient(account, {
    fetch: google.fetch,
    now: () => 1_000_000,
  });

  await client.send("device-token", {});

  const form = new URLSearchParams(google.calls[0].init.body as string);
  strictEqual(
    form.get("grant_type"),
    "urn:ietf:params:oauth:grant-type:jwt-bearer",
  );
  const [header, claims, signature] = form.get("assertion")!.split(".");
  deepStrictEqual(json(header), { alg: "RS256", typ: "JWT" });
  deepStrictEqual(json(claims), {
    iss: "push@demo-project.example",
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth.example/token",
    iat: 1000,
    exp: 4600,
  });
  strictEqual(
    await crypto.subtle.verify(
      "RSASSA-PKCS1-v1_5",
      publicKey,
      decode(signature),
      new TextEncoder().encode(`${header}.${claims}`),
    ),
    true,
  );
});

Deno.test("reuses the access token until it is about to expire", async () => {
  const [account] = await serviceAccount();
  const google = fakeGoogle();
  let time = 0;
  const client = createFcmClient(account, {
    fetch: google.fetch,
    now: () => time,
  });
  const tokenRequests = () =>
    google.calls.filter((call) => call.url === account.token_uri).length;

  await client.send("device-token", {});
  time = 3_500_000;
  await client.send("device-token", {});
  strictEqual(tokenRequests(), 1);

  time = 3_550_000;
  await client.send("device-token", {});
  strictEqual(tokenRequests(), 2);
});

Deno.test("reports an unregistered or invalid token", async () => {
  const [account] = await serviceAccount();
  const google = fakeGoogle(
    unregistered(),
    fcmError(400, {
      status: "INVALID_ARGUMENT",
      message: "The registration token is not a valid FCM registration token",
    }),
    fcmError(400, {
      status: "INVALID_ARGUMENT",
      details: [{ fieldViolations: [{ field: "message.token" }] }],
    }),
  );
  const client = createFcmClient(account, { fetch: google.fetch });

  for (let i = 0; i < 3; i++) {
    strictEqual(await client.send("device-token", {}), "invalid-token");
  }
});

Deno.test("throws on any other failure, so that the token is kept", async () => {
  const [account] = await serviceAccount();
  const failures = [
    fcmError(400, {
      status: "INVALID_ARGUMENT",
      message: "Invalid value at 'message.data'",
    }),
    // A wrong project ID, not a dead token.
    fcmError(404, { status: "NOT_FOUND" }),
    fcmError(403, { status: "PERMISSION_DENIED" }),
    new Response("unavailable", { status: 503 }),
  ];
  const google = fakeGoogle(...failures);
  const client = createFcmClient(account, { fetch: google.fetch });

  for (let i = 0; i < 4; i++) {
    await rejects(client.send("device-token", {}), /FCM send failed/);
  }
});

Deno.test("throws when no access token is given", async () => {
  const [account] = await serviceAccount();
  const client = createFcmClient(account, {
    fetch: () => Promise.resolve(new Response("no", { status: 401 })),
  });

  await rejects(client.send("device-token", {}), /access token/);
});
