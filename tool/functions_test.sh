#!/usr/bin/env bash
# Checks and tests every Edge Function in supabase/functions/: format, lint,
# types, Deno tests. Each folder is run on its own, with its own deno.json.
# A function without tests fails; shared code in _* folders may have none.
set -euo pipefail
cd "$(dirname "$0")/.."
shopt -s nullglob

# Deno's default cache is in ~/.cache, which the agents' sandbox can't write to.
export DENO_DIR="${DENO_DIR:-$PWD/build/deno}"

folders=(supabase/functions/*/)
if ((${#folders[@]} == 0)); then
  echo 'ok   no Edge Functions yet'
  exit 0
fi

for folder in "${folders[@]}"; do
  name=$(basename "$folder")
  options=()
  if [[ $name == _* ]]; then
    options+=(--permit-no-files)
  fi
  echo "---- $name"
  (
    cd "$folder"
    deno fmt --check
    deno lint
    # Also covers files that no test imports.
    deno check .
    # Tests mock FCM: no network beyond this machine.
    deno test --allow-env --allow-read --allow-net=localhost,127.0.0.1 \
      "${options[@]}"
  )
done
