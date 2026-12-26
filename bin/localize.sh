#!/bin/bash
# Build a multilingual copy of Rex from the translation tables in this repository.
#
#   copy the original Rex.app  →  inject every language under locales/  →  edit Info.plist
#   →  re-sign ad hoc (keeping entitlements and the hardened-runtime flag)  →  optionally launch
#
# The original app, the system language and the official app's language settings are never touched:
# the copy only uses the requested language in its own process, via the -AppleLanguages launch argument.
#
# The copy contains every language; pick one at launch time with --lang. Several languages can run
# side by side (see bin/launch.sh).
set -euo pipefail

SOURCE="/Applications/Rex.app"
DEST="$HOME/Applications/Rex-i18n.app"
LANG_ID="zh-Hans"
DO_LAUNCH=0

REPO="$(cd "$(dirname "$0")/.." && pwd)"
LOCALES="$REPO/locales"
PB=/usr/libexec/PlistBuddy

list_langs() { (cd "$LOCALES" && ls -d *.lproj 2>/dev/null | sed 's/\.lproj$//' | tr '\n' ' '); }

usage() {
  cat <<EOF
Usage: $0 [--source Rex.app] [--dest output.app] [--lang LANGUAGE] [--launch]
  --source   Rex.app to copy from (default /Applications/Rex.app)
  --dest     where to write the copy (default ~/Applications/Rex-i18n.app)
  --lang     language to launch with (default zh-Hans). Available languages: $(list_langs)
  --launch   launch the copy once it is built (only that process uses the language)
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --source) SOURCE="$2"; shift 2 ;;
    --dest)   DEST="$2"; shift 2 ;;
    --lang)   LANG_ID="$2"; shift 2 ;;
    --launch) DO_LAUNCH=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage; exit 2 ;;
  esac
done

[ -d "$SOURCE/Contents/MacOS" ] || { echo "Rex not found: $SOURCE" >&2; exit 1; }
[ "$SOURCE" != "$DEST" ] || { echo "The output path must differ from the original app" >&2; exit 1; }
[ -d "$LOCALES/$LANG_ID.lproj" ] || { echo "No such language: $LANG_ID (available: $(list_langs))" >&2; exit 1; }
LANGS="$(list_langs)"

# REX-VERSION records the Rex version the translation tables were adapted to; warn when the source app differs.
SRC_VER="$("$PB" -c 'Print :CFBundleShortVersionString' "$SOURCE/Contents/Info.plist" 2>/dev/null || echo '?')"
ADP_VER="$(cat "$REPO/REX-VERSION" 2>/dev/null || echo '?')"
if [ "$SRC_VER" != "$ADP_VER" ]; then
  echo "==> WARNING: source Rex is $SRC_VER but the translation tables target $ADP_VER."
  echo "    Strings may have been added or changed. After building, run tools/find-untranslated.py --all"
  echo "    and consider updating REX-VERSION."
else
  echo "==> Rex version $SRC_VER matches the version the translation tables target"
fi

echo "==> Validating translation tables"
for l in $LANGS; do
  plutil -lint "$LOCALES/$l.lproj/Localizable.strings" "$LOCALES/$l.lproj/InfoPlist.strings" >/dev/null
  # Exact duplicate-key check in Python: macOS sort/uniq collation ignores punctuation and would report
  # "Settings" and "Settings…" as duplicates of each other.
  python3 - "$LOCALES/$l.lproj/Localizable.strings" "$l" <<'EOF'
import re, sys, collections
keys = [m.group(1) for line in open(sys.argv[1], encoding="utf-8")
        for m in [re.match(r'^"((?:[^"\\]|\\.)*)" = ', line)] if m]
dup = [k for k, v in collections.Counter(keys).items() if v > 1]
print(f"    {sys.argv[2]}: {len(keys)} strings, duplicate keys: {dup if dup else 'none'}")
sys.exit(1 if dup else 0)
EOF
done

echo "==> Copying $SOURCE -> $DEST"
rm -rf "$DEST"
mkdir -p "$(dirname "$DEST")"
# --clone uses APFS clonefile so unchanged files share blocks with the source app (near-zero extra disk usage).
ditto --clone "$SOURCE" "$DEST"

echo "==> Injecting languages: $LANGS"
for l in $LANGS; do
  ditto "$LOCALES/$l.lproj" "$DEST/Contents/Resources/$l.lproj"
done

PLIST="$DEST/Contents/Info.plist"
echo "==> Editing Info.plist (CFBundleLocalizations / CFBundleAllowMixedLocalizations)"
"$PB" -c 'Delete :CFBundleAllowMixedLocalizations' "$PLIST" 2>/dev/null || true
"$PB" -c 'Delete :CFBundleLocalizations' "$PLIST" 2>/dev/null || true
"$PB" -c 'Add :CFBundleLocalizations array' -c 'Add :CFBundleLocalizations:0 string en' "$PLIST"
i=1
for l in $LANGS; do
  "$PB" -c "Add :CFBundleLocalizations:$i string $l" "$PLIST"
  i=$((i + 1))
done
"$PB" -c 'Add :CFBundleAllowMixedLocalizations bool true' "$PLIST"

echo "==> Re-signing ad hoc"
codesign --force --deep --sign - --preserve-metadata=entitlements,flags "$DEST" 2>&1 | tail -1
codesign --verify --deep --strict "$DEST" && echo "    signature verified"

if [ "$DO_LAUNCH" -eq 1 ]; then
  "$REPO/bin/launch.sh" --app "$DEST" --lang "$LANG_ID" --restart
fi

echo "Done: $DEST"
