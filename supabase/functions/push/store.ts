/** The database, as the function needs it. */
export interface Store {
  /** The one token of the user, if any. */
  pushToken(userId: string): Promise<string | undefined>;
  displayName(userId: string): Promise<string | undefined>;
  /** Removes the token unless the user has registered another since. */
  deletePushToken(userId: string, token: string): Promise<void>;
}

/** Reads and writes through the REST API as `service_role`. */
export function createStore(
  url: string,
  serviceKey: string,
  fetch: typeof globalThis.fetch = globalThis.fetch,
): Store {
  async function request(
    table: string,
    query: Record<string, string>,
    method = "GET",
  ): Promise<Response> {
    const response = await fetch(
      `${url}/rest/v1/${table}?${new URLSearchParams(query)}`,
      {
        method,
        headers: {
          apikey: serviceKey,
          authorization: `Bearer ${serviceKey}`,
        },
      },
    );
    if (!response.ok) {
      await response.body?.cancel();
      throw new Error(`Database request failed: HTTP ${response.status}`);
    }
    return response;
  }

  async function column(
    table: string,
    name: string,
    key: string,
    value: string,
  ): Promise<string | undefined> {
    const response = await request(table, {
      select: name,
      [key]: `eq.${value}`,
    });
    const rows: Record<string, string>[] = await response.json();
    return rows[0]?.[name];
  }

  return {
    pushToken: (userId) => column("push_tokens", "token", "user_id", userId),
    displayName: (userId) => column("profiles", "display_name", "id", userId),
    async deletePushToken(userId, token) {
      const response = await request(
        "push_tokens",
        { user_id: `eq.${userId}`, token: `eq.${token}` },
        "DELETE",
      );
      await response.body?.cancel();
    },
  };
}
