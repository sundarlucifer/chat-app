#!/usr/bin/env bash
# Runs test_integration/, or only the files given as arguments, against the
# running local Supabase stack.
set -euo pipefail
cd "$(dirname "$0")/.."

# The local API keys, read from the stack so that none are stored here.
keys=$(supabase status -o env 2>/dev/null |
  grep -E '^(ANON_KEY|SERVICE_ROLE_KEY)=')
while IFS='=' read -r name value; do
  value=${value#\"}
  export "$name=${value%\"}"
done <<<"$keys"

flutter test "${@:-test_integration}" --reporter=failures-only
