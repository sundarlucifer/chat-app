#!/usr/bin/env bash
# Sets the push secrets of the hosted project: a new shared secret for the
# `push` function and for the Vault, the function's URL, and the FCM key.
# Run it yourself, from the repo root (DEPLOY.md). Safe to run again, which
# rotates the secret. No secret is printed or passed as an argument.
set -euo pipefail
umask 077

dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT

python3 -I - "$dir" <<'PY'
import json, pathlib, secrets, sys

out = pathlib.Path(sys.argv[1])
url = json.load(open("config/hosted.json"))["SUPABASE_URL"].rstrip("/")
ref = url.split("//")[1].split(".")[0]
linked = pathlib.Path("supabase/.temp/project-ref").read_text().strip()
if ref != linked:
    sys.exit("The linked project is not the one in config/hosted.json.")

key = json.dumps(
    json.load(open("config/fcm-service-account.json")), separators=(",", ":")
)
secret = secrets.token_hex(32)
(out / "functions.env").write_text(
    f"PUSH_FUNCTION_SECRET={secret}\nFCM_SERVICE_ACCOUNT='{key}'\n"
)

# One statement, creating each Vault secret or replacing its value.
values = {
    "push_function_url": f"{url}/functions/v1/push",
    "push_function_secret": secret,
}
body = "".join(
    f"""
  select id into existing from vault.secrets where name = '{name}';
  if existing is null then
    perform vault.create_secret('{value}', '{name}');
  else
    perform vault.update_secret(existing, '{value}');
  end if;"""
    for name, value in values.items()
)
(out / "vault.sql").write_text(
    f"do $$\ndeclare existing uuid;\nbegin{body}\nend $$;\n"
)
PY

supabase secrets set --env-file "$dir/functions.env"
# stdout is dropped in case the CLI echoes the statement; prompts use stderr.
supabase db query --remote -f "$dir/vault.sql" >/dev/null
echo "Set the function secrets and the Vault secrets."
