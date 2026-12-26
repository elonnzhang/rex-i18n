#!/bin/bash
# rex-i18n one-step install: build the multilingual Rex copy and install the Rex command-palette actions.
#
#   ./install.sh                   Build the copy and install the Rex actions
#   ./install.sh --launch          Same, then launch an instance in Simplified Chinese
#   ./install.sh --lang ja --launch
#   ./install.sh --no-actions      Build the copy only, skip the Rex actions
#   ./install.sh --uninstall       Quit and delete the copy and remove the Rex actions (official app untouched)
#
# Never touches /Applications/Rex.app, the system language, or the official app's configuration.
set -euo pipefail

REPO="$(cd "$(dirname "$0")" && pwd)"
SOURCE="/Applications/Rex.app"
DEST="$HOME/Applications/Rex-i18n.app"
LANG_ID="zh-Hans"
DO_LAUNCH=0
DO_ACTIONS=1
DO_UNINSTALL=0

usage() {
  sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --source)     SOURCE="$2"; shift 2 ;;
    --dest)       DEST="$2"; shift 2 ;;
    --lang)       LANG_ID="$2"; shift 2 ;;
    --launch)     DO_LAUNCH=1; shift ;;
    --no-actions) DO_ACTIONS=0; shift ;;
    --uninstall)  DO_UNINSTALL=1; shift ;;
    -h|--help)    usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage; exit 2 ;;
  esac
done

step() { printf '\n==> %s\n' "$1"; }

if [ "$DO_UNINSTALL" -eq 1 ]; then
  step "Quitting copy instances"
  if [ -d "$DEST" ]; then "$REPO/bin/launch.sh" --app "$DEST" --quit; else echo "Copy not found, skipping"; fi
  step "Deleting copy $DEST"
  rm -rf "$DEST"
  if command -v rex >/dev/null 2>&1; then
    step "Removing Rex actions"
    "$REPO/bin/install-rex-actions.sh" --remove
  else
    echo "The rex command was not found; remove the block marked rex-i18n from ~/.config/rex/init.lua manually"
  fi
  printf '\nDone. The official Rex app is untouched.\n'
  exit 0
fi

# ---------- preflight ----------
step "Preflight"
[ "$(uname -s)" = "Darwin" ] || { echo "macOS only" >&2; exit 1; }
[ -d "$SOURCE/Contents/MacOS" ] || { echo "Rex not found: $SOURCE (use --source to point at it)" >&2; exit 1; }
echo "Rex version: $(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$SOURCE/Contents/Info.plist" 2>/dev/null || echo '?'); translation tables target: $(cat "$REPO/REX-VERSION" 2>/dev/null || echo '?')"
if [ "$DO_ACTIONS" -eq 1 ]; then
  if command -v rex >/dev/null 2>&1; then
    echo "rex command: $(command -v rex)"
  else
    echo "rex command not found; skipping the Rex actions (install them later with bin/install-rex-actions.sh)"
    DO_ACTIONS=0
  fi
fi

# ---------- build ----------
step "Building the copy"
"$REPO/bin/localize.sh" --source "$SOURCE" --dest "$DEST"

# ---------- Rex actions ----------
if [ "$DO_ACTIONS" -eq 1 ]; then
  step "Installing Rex actions into ~/.config/rex/init.lua"
  "$REPO/bin/install-rex-actions.sh"
fi

# ---------- launch ----------
if [ "$DO_LAUNCH" -eq 1 ]; then
  step "Launching the copy in ${LANG_ID}"
  "$REPO/bin/launch.sh" --app "$DEST" --lang "$LANG_ID"
fi

# ---------- summary ----------
cat <<EOF

Done.
  Copy:          $DEST
  Languages:     $("$REPO/bin/launch.sh" --app "$DEST" --list | cut -f1 | tr '\n' ' ')
  Launch:        $REPO/bin/launch.sh --lang <language>      (several languages can run side by side)
  Quit:          Press Cmd-Q in the copy, or $REPO/bin/launch.sh --quit
EOF
if [ "$DO_ACTIONS" -eq 1 ]; then
  cat <<EOF
  Rex actions:   "Rex i18n: Launch Multilingual Copy…" (Opt-Cmd-I), "…Rebuild…" (Shift-Opt-Cmd-I), "…Quit All…" in the command palette
EOF
fi
echo "  Note:         The copy shares its settings with the official app; do not change options inside the copy."
