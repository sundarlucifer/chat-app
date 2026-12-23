#!/usr/bin/env bash
# Renders mockups.html to PNGs: png/<screen>_<state>.png (360x800 dp at 2x),
# overview/<screen>.png (all states side by side) and overview/system.png.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p png overview

shot() { # query width height scale output
  XDG_CONFIG_HOME="$tmp" XDG_CACHE_HOME="$tmp" timeout 60 chromium --headless=new \
    --disable-gpu --disable-crash-reporter --user-data-dir="$tmp/profile" \
    --hide-scrollbars --allow-file-access-from-files --virtual-time-budget=2000 \
    --force-device-scale-factor="$4" --window-size="$2,$3" \
    --screenshot="$PWD/$5" "file://$PWD/mockups.html?s=$1" >/dev/null 2>&1
}

# screen list comes from mockups.html itself
list=$(XDG_CONFIG_HOME="$tmp" XDG_CACHE_HOME="$tmp" chromium --headless=new --disable-gpu \
  --disable-crash-reporter --user-data-dir="$tmp/profile" --dump-dom \
  "file://$PWD/mockups.html?s=list" 2>/dev/null | sed -n 's/.*<div id="root">\([^<]*\)<\/div>.*/\1/p')

for s in $list; do shot "$s" 360 800 2 "png/$s.png"; done
for name in $(printf '%s\n' $list | cut -d_ -f1 | uniq); do
  n=$(printf '%s\n' $list | grep -c "^${name}_")
  cols=$(( n > 5 ? 5 : n )) rows=$(( (n + 4) / 5 ))
  shot "group-$name" $(( 40 + cols * 384 )) $(( 40 + rows * 852 )) 1 "overview/$name.png"
done
shot sheet 1152 1040 1 overview/system.png
echo "rendered $(ls png | wc -l) screens"
