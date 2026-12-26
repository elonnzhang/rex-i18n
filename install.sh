#!/bin/bash
# rex-i18n one-step install: build the multilingual Rex copy and install the Rex command-palette actions.
#
#   ./install.sh                   Build the copy and install the Rex actions
#   ./install.sh --launch          Same, then launch an instance in Simplified Chinese
#   ./install.sh --lang ja --launch
#   ./install.sh --no-actions      Build the copy only, skip the Rex actions
#   ./install.sh --uninstall       Quit and delete the copy and remove the Rex actions (official app untouched)
#
#   curl -fsSL https://raw.githubusercontent.com/elonnzhang/rex-i18n/main/install.sh | bash -s -- --launch
#   (online install: downloads the repository into ~/.rex-i18n, then runs this script from there)
#
# Never touches /Applications/Rex.app, the system language, or the official app's configuration.
set -euo pipefail

# Online install via "curl ... | bash": there is no repository on disk ($0 is just "bash").
# Download the repository tarball from GitHub into $REX_I18N_DIR (default ~/.rex-i18n) and re-run
# install.sh from there, so the Rex actions point at a stable directory.
SELF="${BASH_SOURCE[0]:-}"
SELF_DIR=""
if [ -n "$SELF" ] && [ -f "$SELF" ]; then SELF_DIR="$(cd "$(dirname "$SELF")" && pwd)"; fi
if [ -z "$SELF_DIR" ] || [ ! -f "$SELF_DIR/bin/localize.sh" ]; then
  REX_I18N_DIR="${REX_I18N_DIR:-$HOME/.rex-i18n}"
  REX_I18N_REPO_URL="${REX_I18N_REPO_URL:-https://github.com/elonnzhang/rex-i18n}"
  echo "==> Downloading rex-i18n into $REX_I18N_DIR"
  command -v curl >/dev/null 2>&1 || { echo "curl is required" >&2; exit 1; }
  command -v tar >/dev/null 2>&1 || { echo "tar is required" >&2; exit 1; }
  TMP_DIR="$(mktemp -d)"
  trap 'rm -rf "$TMP_DIR"' EXIT
  curl -fsSL "$REX_I18N_REPO_URL/archive/refs/heads/main.tar.gz" | tar -xz -C "$TMP_DIR"
  [ -d "$TMP_DIR/rex-i18n-main" ] || { echo "Unexpected archive layout from $REX_I18N_REPO_URL" >&2; exit 1; }
  rm -rf "$REX_I18N_DIR"
  mkdir -p "$(dirname "$REX_I18N_DIR")"
  mv "$TMP_DIR/rex-i18n-main" "$REX_I18N_DIR"
  rm -rf "$TMP_DIR"
  trap - EXIT
  exec "$REX_I18N_DIR/install.sh" "$@"
fi

REPO="$SELF_DIR"
SOURCE="/Applications/Rex.app"
DEST="$HOME/Applications/Rex-i18n.app"
LANG_ID="zh-Hans"
DO_LAUNCH=0
DO_ACTIONS=1
DO_UNINSTALL=0

usage() {
  sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'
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
    echo "The rex command was not found; remove ~/.config/rex/plugins/rex-i18n.lua and the block marked rex-i18n in ~/.config/rex/init.lua manually"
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
  step "Installing Rex plugin into ~/.config/rex/plugins/rex-i18n.lua (loaded from ~/.config/rex/init.lua)"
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
