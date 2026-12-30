#!/usr/bin/env bash
# Sets the push secrets of the hosted project: a new shared secret for the
# `push` function and for the Vault, the function's URL, and the FCM key.
# Run it yourself, from the repo root (DEPLOY.md). It shows the target project
# and the changes, and writes nothing until you answer "yes". Safe to run again,
# which rotates the secret. No secret is printed or passed as an argument.
set -euo pipefail
umask 077

dir=$(mktemp -d)
# What to report if the script stops while writing to the hosted project.
halfway=""
finish() {
  rm -rf "$dir"
  if [ -n "$halfway" ]; then echo "$halfway" >&2; fi
}
trap finish EXIT

ref=$(python3 -I - "$dir" <<'PY'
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
print(ref)
PY
)

# The CLI's own prompt for the Vault statement needs the statement's output on
# the terminal, which would show the secret. So the script asks, once, for both
# writes, and passes --yes to the CLI.
cat <<EOF
Target: hosted Supabase project $ref
This will create or replace:
  - function secrets: PUSH_FUNCTION_SECRET, FCM_SERVICE_ACCOUNT
  - Vault secrets: push_function_url, push_function_secret
EOF
printf 'Type "yes" to continue: '
read -r answer || answer=""
if [ "$answer" != yes ]; then
  echo "Nothing was changed."
  exit 1
fi

halfway="Failed while setting the function secrets: they may or may not have
changed, and the Vault was not touched. Run this script again."
supabase secrets set --remote="$ref" --yes --env-file "$dir/functions.env"

halfway="The function has the new secret, but the Vault may not, so pushes can
fail until both match. Run this script again."
# Output is held back in case the CLI echoes the statement, which has the secret.
if ! supabase db query --remote="$ref" --yes -f "$dir/vault.sql" \
  >/dev/null 2>"$dir/query.log"; then
  sed -E 's/[0-9a-f]{64}/<secret>/g' "$dir/query.log" >&2
  exit 1
fi

halfway=""
echo "Set the function secrets and the Vault secrets."
