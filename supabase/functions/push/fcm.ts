/** The fields used of a Firebase service account key file. */
export interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
  token_uri: string;
}

export type SendResult = "sent" | "invalid-token";

export interface FcmClient {
  /**
   * Sends one high-priority data-only message (Q62). Throws on any failure
   * other than a dead token.
   */
  send(token: string, data: Record<string, string>): Promise<SendResult>;
}

interface FcmError {
  status?: string;
  message?: string;
  details?: {
    errorCode?: string;
    fieldViolations?: { field?: string }[];
  }[];
}

const scope = "https://www.googleapis.com/auth/firebase.messaging";

/** How long before its expiry an access token is replaced. */
const expiryMarginMs = 60_000;

export function createFcmClient(
  account: ServiceAccount,
  { fetch = globalThis.fetch, now = Date.now } = {},
): FcmClient {
  let cached: { token: string; expiresAt: number } | undefined;

  async function accessToken(): Promise<string> {
    if (cached && now() < cached.expiresAt - expiryMarginMs) {
      return cached.token;
    }
    const issuedAt = now();
    const response = await fetch(account.token_uri, {
      method: "POST",
      headers: { "content-type": "application/x-www-form-urlencoded" },
      body: new URLSearchParams({
        grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
        assertion: await signedJwt(account, Math.floor(issuedAt / 1000)),
      }).toString(),
    });
    if (!response.ok) {
      await response.body?.cancel();
      throw new Error(`No access token: HTTP ${response.status}`);
    }
    const body = await response.json();
    cached = {
      token: body.access_token,
      expiresAt: issuedAt + body.expires_in * 1000,
    };
    return cached.token;
  }

  return {
    async send(token, data) {
      const response = await fetch(
        `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`,
        {
          method: "POST",
          headers: {
            authorization: `Bearer ${await accessToken()}`,
            "content-type": "application/json",
          },
          body: JSON.stringify({
            message: { token, data, android: { priority: "HIGH" } },
          }),
        },
      );
      if (response.ok) {
        await response.body?.cancel();
        return "sent";
      }
      const error: FcmError | undefined = await response.json()
        .then((body) => body.error, () => undefined);
      if (isDeadToken(error)) return "invalid-token";
      // Only the status: the response can quote the request.
      throw new Error(
        `FCM send failed: HTTP ${response.status} ${error?.status ?? ""}`,
      );
    },
  };
}

/**
 * Whether the error is about the token itself. `INVALID_ARGUMENT` is also the
 * answer to a bad payload, which must not cost anyone their token.
 */
function isDeadToken(error: FcmError | undefined): boolean {
  const details = error?.details ?? [];
  if (details.some((detail) => detail.errorCode === "UNREGISTERED")) {
    return true;
  }
  return error?.status === "INVALID_ARGUMENT" &&
    (/registration token/i.test(error.message ?? "") ||
      details.some((detail) =>
        detail.fieldViolations?.some((v) => v.field === "message.token")
      ));
}

async function signedJwt(
  account: ServiceAccount,
  issuedAt: number,
): Promise<string> {
  const pem = account.private_key.replace(/-----[^-]+-----|\s/g, "");
  const key = await crypto.subtle.importKey(
    "pkcs8",
    Uint8Array.from(atob(pem), (c) => c.charCodeAt(0)),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const encoder = new TextEncoder();
  const unsigned = [
    { alg: "RS256", typ: "JWT" },
    {
      iss: account.client_email,
      scope,
      aud: account.token_uri,
      iat: issuedAt,
      exp: issuedAt + 3600,
    },
  ].map((part) => base64Url(encoder.encode(JSON.stringify(part)))).join(".");
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    encoder.encode(unsigned),
  );
  return `${unsigned}.${base64Url(new Uint8Array(signature))}`;
}

function base64Url(bytes: Uint8Array): string {
  return btoa(String.fromCharCode(...bytes))
    .replaceAll("+", "-")
    .replaceAll("/", "_")
    .replaceAll("=", "");
}
