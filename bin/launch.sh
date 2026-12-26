#!/bin/bash
# Launch an already-built multilingual copy of Rex in a given language (no rebuild).
# Different languages can run at the same time: each instance is its own process.
set -euo pipefail

APP="$HOME/Applications/Rex-i18n.app"
LANG_ID="zh-Hans"
DO_RESTART=0
DO_LIST=0
DO_QUIT=0
# Match only processes whose command line starts with the copy's executable path plus a space.
# A plain substring match could kill an unrelated shell whose command line merely mentions that path.
EXE_PATTERN="^$APP/Contents/MacOS/Rex "
instances() { pgrep -f "$EXE_PATTERN" || true; }

usage() {
  cat <<EOF
Usage: $0 [--lang LANGUAGE] [--app copy.app] [--restart]
       $0 --list
  --lang     language to launch (default zh-Hans), e.g. zh-Hans zh-Hant ja ko fr de es it pt-BR ru
  --app      the built copy (default ~/Applications/Rex-i18n.app)
  --restart  quit every running instance of the copy first, then launch
  --quit     quit every running instance of the copy (the official app is unaffected)
  --list     list the languages in the copy as "ID<Tab>display name" (for the Rex actions and other callers)
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --lang)    LANG_ID="$2"; shift 2 ;;
    --app)     APP="$2"; shift 2 ;;
    --restart) DO_RESTART=1; shift ;;
    --list)    DO_LIST=1; shift ;;
    --quit)    DO_QUIT=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage; exit 2 ;;
  esac
done

if [ "$DO_QUIT" -eq 1 ]; then
  OLD="$(instances)"
  if [ -z "$OLD" ]; then echo "No running instances"; exit 0; fi
  # shellcheck disable=SC2086
  kill -TERM $OLD
  echo "Quit instances: $OLD"
  exit 0
fi

if [ "$DO_LIST" -eq 1 ]; then
  for d in "$APP"/Contents/Resources/*.lproj; do
    [ -e "$d/InfoPlist.strings" ] || continue
    id="$(basename "$d" .lproj)"
    name="$(sed -n -E 's/^"CFBundleDisplayName" = "(.*)";$/\1/p' "$d/InfoPlist.strings" | head -1)"
    printf '%s\t%s\n' "$id" "${name:-$id}"
  done
  exit 0
fi

[ -d "$APP/Contents/Resources/$LANG_ID.lproj" ] || {
  echo "The copy has no language $LANG_ID (available: $(cd "$APP/Contents/Resources" && ls -d *.lproj | sed 's/\.lproj$//' | tr '\n' ' '))" >&2
  exit 1
}

if [ "$DO_RESTART" -eq 1 ]; then
  OLD="$(instances)"
  if [ -n "$OLD" ]; then
    echo "    Quitting previous instances: $OLD"
    # shellcheck disable=SC2086
    kill -TERM $OLD
    sleep 2
  fi
fi

# -AppleLanguages is a launch argument, so it applies to this process only;
# -SUEnableAutomaticChecks NO disables Sparkle's automatic update checks for this process.
open -n -a "$APP" --args -AppleLanguages "($LANG_ID)" -SUEnableAutomaticChecks NO
sleep 3
echo "Launched $(basename "$APP") in ${LANG_ID}, PID: $(instances | tr '\n' ' ')"
