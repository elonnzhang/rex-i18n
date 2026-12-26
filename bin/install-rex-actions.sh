#!/bin/bash
# Install the rex-i18n plugin into Rex's plugins directory and load it from Rex's configuration file (init.lua).
#
#   plugin file:  <config dir>/plugins/rex-i18n.lua   (rendered from plugin-rex-i18n/rex-i18n.lua)
#   init.lua:     a small block marked "rex-i18n" with a dofile line that loads the plugin
#
#   --remove      delete the plugin file and remove the block from init.lua
#                 (init.lua itself is deleted only if nothing else is left in it)
#
# Rex's own config loader reads only init.lua; it does not scan the plugins directory by itself,
# hence the dofile line. The block in init.lua is idempotent: repeated installs replace only that block.
#
# plugin-rex-i18n/rex-i18n.lua is a template: @REPO@ is replaced with this repository's actual path,
# derived from this script's own location.
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$REPO/plugin-rex-i18n/rex-i18n.lua"

if [ -n "${REX_CONFIG:-}" ]; then
  DEST="$REX_CONFIG"
elif [ -n "${XDG_CONFIG_HOME:-}" ]; then
  DEST="$XDG_CONFIG_HOME/rex/init.lua"
else
  DEST="$HOME/.config/rex/init.lua"
fi
CONFIG_DIR="$(dirname "$DEST")"
PLUGIN_DIR="$CONFIG_DIR/plugins"
PLUGIN_FILE="$PLUGIN_DIR/rex-i18n.lua"

BEGIN='-- >>> rex-i18n begin'
END='-- <<< rex-i18n end'

# Escape a path for use inside a Lua double-quoted string.
lua_escape() {
  local s="${1//\\/\\\\}"
  s="${s//\"/\\\"}"
  printf '%s' "$s"
}

# Render the plugin file with the repository path filled in.
render_plugin() {
  awk -v repo="$(lua_escape "$REPO")" '{gsub("@REPO@", repo); print}' "$SRC"
}

# Render the block added to init.lua: just a dofile of the installed plugin file.
render_block() {
  printf '%s\n' "$BEGIN"
  printf '%s\n' "-- Managed by rex-i18n/bin/install-rex-actions.sh; loads the rex-i18n plugin in the plugins directory."
  printf 'dofile("%s")\n' "$(lua_escape "$PLUGIN_FILE")"
  printf '%s\n' "$END"
}

# Print the file without our block (from the BEGIN line through the END line).
strip_block() {
  awk -v b="$BEGIN" -v e="$END" '
    index($0, b) { skip = 1 }
    skip && index($0, e) { skip = 0; next }
    !skip { print }
  ' "$1"
}

reload() {
  if command -v rex >/dev/null 2>&1; then
    echo "==> rex config check"
    rex config check
    echo "==> rex config reload"
    rex config reload
  else
    echo "The rex command was not found; the plugin takes effect when Rex next loads its config"
  fi
}

if [ "${1:-}" = "--remove" ]; then
  if [ -e "$PLUGIN_FILE" ]; then
    rm -f "$PLUGIN_FILE"
    echo "Deleted $PLUGIN_FILE"
    rmdir "$PLUGIN_DIR" 2>/dev/null || true
  else
    echo "Plugin file not found: $PLUGIN_FILE"
  fi
  if [ -e "$DEST" ] && grep -q -F -- "$BEGIN" "$DEST"; then
    strip_block "$DEST" > "$DEST.tmp"
    if [ -z "$(tr -d '[:space:]' < "$DEST.tmp")" ]; then
      rm -f "$DEST.tmp" "$DEST"
      echo "Deleted $DEST (it contained nothing but the rex-i18n block)"
    else
      mv "$DEST.tmp" "$DEST"
      echo "Removed the rex-i18n block from $DEST"
    fi
  fi
  reload
  exit 0
fi

mkdir -p "$PLUGIN_DIR"
render_plugin > "$PLUGIN_FILE"
echo "Installed $PLUGIN_FILE"

mkdir -p "$CONFIG_DIR"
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
  echo "Appended the rex-i18n block to $DEST"
fi

echo
reload
