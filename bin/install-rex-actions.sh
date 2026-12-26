#!/bin/bash
# Install plugin-rex-i18n/init.lua into Rex's configuration file (init.lua) and reload the server config.
#
#   config file missing         → write it
#   our block already present   → replace that block (the rest of the file is kept)
#   file exists without block   → append the block to the end
#   --remove                    → delete the block (and the file itself if nothing else is left)
#
# plugin-rex-i18n/init.lua is a template: @REPO@ is replaced with this repository's actual path,
# derived from this script's own location.
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$REPO/plugin-rex-i18n/init.lua"

# Render the block with the repository path filled in. Backslashes and double quotes are escaped for a Lua string literal.
render_block() {
  local luapath="${REPO//\\/\\\\}"
  luapath="${luapath//\"/\\\"}"
  awk -v repo="$luapath" '{gsub("@REPO@", repo); print}' "$SRC"
}

if [ -n "${REX_CONFIG:-}" ]; then
  DEST="$REX_CONFIG"
elif [ -n "${XDG_CONFIG_HOME:-}" ]; then
  DEST="$XDG_CONFIG_HOME/rex/init.lua"
else
  DEST="$HOME/.config/rex/init.lua"
fi

BEGIN='-- >>> rex-i18n begin'
END='-- <<< rex-i18n end'

# Print the file without our block (from the BEGIN line through the END line).
strip_block() {
  awk -v b="$BEGIN" -v e="$END" '
    index($0, b) { skip = 1 }
    skip && index($0, e) { skip = 0; next }
    !skip { print }
  ' "$1"
}

remove_block() {
  if [ ! -e "$DEST" ]; then echo "Config file not found: ${DEST}"; return 0; fi
  strip_block "$DEST" > "$DEST.tmp"
  if [ -z "$(tr -d '[:space:]' < "$DEST.tmp")" ]; then
    rm -f "$DEST.tmp" "$DEST"
    echo "Deleted ${DEST} (it contained nothing but the rex-i18n block)"
  else
    mv "$DEST.tmp" "$DEST"
    echo "Removed the rex-i18n block from ${DEST}"
  fi
  if command -v rex >/dev/null 2>&1; then
    echo "==> rex config reload"
    rex config reload
  fi
}

if [ "${1:-}" = "--remove" ]; then
  remove_block
  exit 0
fi

mkdir -p "$(dirname "$DEST")"
if [ ! -e "$DEST" ]; then
  render_block > "$DEST"
  echo "Created $DEST"
elif grep -q -F -- "$BEGIN" "$DEST"; then
  strip_block "$DEST" > "$DEST.tmp"
  render_block >> "$DEST.tmp"
  mv "$DEST.tmp" "$DEST"
  echo "Updated the rex-i18n block in $DEST"
else
  { printf '\n\n'; render_block; } >> "$DEST"
  echo "Appended to $DEST"
fi

echo
echo "==> rex config check"
rex config check
echo "==> rex config reload"
rex config reload
