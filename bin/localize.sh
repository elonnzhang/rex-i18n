#!/bin/bash
# 用本仓库的翻译资源构建一个多语言版 Rex 副本。
#
#   复制原始 Rex.app  →  注入 locales/ 下所有语言  →  修改 Info.plist
#   →  ad-hoc 重签（保留 entitlements 和 hardened runtime 标志）  →  可选：以指定语言启动
#
# 不会改动原始 App，也不会改动系统或正式版的语言设置：副本只在自己的进程里
# 通过启动参数 -AppleLanguages 使用指定语言。
#
# 副本内含全部语言，启动时用 --lang 选择；几种语言可以同时运行（见 bin/launch.sh）。
set -euo pipefail

SOURCE="/Applications/Rex.app"
DEST="$HOME/Applications/Rex-i18n.app"
LANG_ID="zh-Hans"
DO_LAUNCH=0

REPO="$(cd "$(dirname "$0")/.." && pwd)"
LOCALES="$REPO/locales"
PB=/usr/libexec/PlistBuddy

usage() {
  cat <<EOF
用法: $0 [--source Rex.app] [--dest 输出路径.app] [--lang 语言] [--launch]
  --source   要复制的原始 Rex（默认 /Applications/Rex.app）
  --dest     副本输出路径（默认 ~/Applications/Rex-i18n.app）
  --lang     启动时使用的语言（默认 zh-Hans）。可用语言见 locales/ 目录：
             $(cd "$LOCALES" && ls -d *.lproj 2>/dev/null | sed 's/\.lproj$//' | tr '\n' ' ')
  --launch   构建完成后启动副本（仅该进程使用指定语言）
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --source) SOURCE="$2"; shift 2 ;;
    --dest)   DEST="$2"; shift 2 ;;
    --lang)   LANG_ID="$2"; shift 2 ;;
    --launch) DO_LAUNCH=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "未知参数: $1" >&2; usage; exit 2 ;;
  esac
done

[ -d "$SOURCE/Contents/MacOS" ] || { echo "找不到 Rex: $SOURCE" >&2; exit 1; }
[ "$SOURCE" != "$DEST" ] || { echo "输出路径不能和原始 App 相同" >&2; exit 1; }
[ -d "$LOCALES/$LANG_ID.lproj" ] || { echo "没有语言: $LANG_ID（可用: $(cd "$LOCALES" && ls -d *.lproj | sed 's/\.lproj$//' | tr '\n' ' ')）" >&2; exit 1; }
LANGS="$(cd "$LOCALES" && ls -d *.lproj | sed 's/\.lproj$//' | tr '\n' ' ')"

# 翻译表适配的 Rex 版本记录在 REX-VERSION；源 App 版本不同时提示检查新增文字
SRC_VER="$("$PB" -c 'Print :CFBundleShortVersionString' "$SOURCE/Contents/Info.plist" 2>/dev/null || echo '?')"
ADP_VER="$(cat "$REPO/REX-VERSION" 2>/dev/null || echo '?')"
if [ "$SRC_VER" != "$ADP_VER" ]; then
  echo "==> 注意: 源 Rex 是 $SRC_VER，翻译表适配的是 $ADP_VER。可能有新增或改动的文字，"
  echo "    构建后运行 tools/find-untranslated.py --all 检查，并考虑更新 REX-VERSION。"
else
  echo "==> Rex 版本 $SRC_VER 与翻译表适配的版本一致"
fi

echo "==> 校验翻译文件"
for l in $LANGS; do
  plutil -lint "$LOCALES/$l.lproj/Localizable.strings" "$LOCALES/$l.lproj/InfoPlist.strings" >/dev/null
  # 用 Python 做精确的重复 key 检查（macOS 的 sort/uniq 会忽略标点，会把 "Settings" 和 "Settings…" 当成重复）
  python3 - "$LOCALES/$l.lproj/Localizable.strings" "$l" <<'EOF'
import re, sys, collections
keys = [m.group(1) for line in open(sys.argv[1], encoding="utf-8")
        for m in [re.match(r'^"((?:[^"\\]|\\.)*)" = ', line)] if m]
dup = [k for k, v in collections.Counter(keys).items() if v > 1]
print(f"    {sys.argv[2]}: {len(keys)} 条，重复 key: {dup if dup else '无'}")
sys.exit(1 if dup else 0)
EOF
done

echo "==> 复制 $SOURCE -> $DEST"
rm -rf "$DEST"
mkdir -p "$(dirname "$DEST")"
ditto "$SOURCE" "$DEST"

echo "==> 注入语言包: $LANGS"
for l in $LANGS; do
  ditto "$LOCALES/$l.lproj" "$DEST/Contents/Resources/$l.lproj"
done

PLIST="$DEST/Contents/Info.plist"
echo "==> 修改 Info.plist（CFBundleLocalizations / CFBundleAllowMixedLocalizations）"
"$PB" -c 'Delete :CFBundleAllowMixedLocalizations' "$PLIST" 2>/dev/null || true
"$PB" -c 'Delete :CFBundleLocalizations' "$PLIST" 2>/dev/null || true
"$PB" -c 'Add :CFBundleLocalizations array' -c 'Add :CFBundleLocalizations:0 string en' "$PLIST"
i=1
for l in $LANGS; do
  "$PB" -c "Add :CFBundleLocalizations:$i string $l" "$PLIST"
  i=$((i + 1))
done
"$PB" -c 'Add :CFBundleAllowMixedLocalizations bool true' "$PLIST"

echo "==> ad-hoc 重签"
codesign --force --deep --sign - --preserve-metadata=entitlements,flags "$DEST" 2>&1 | tail -1
codesign --verify --deep --strict "$DEST" && echo "    签名验证通过"

if [ "$DO_LAUNCH" -eq 1 ]; then
  "$REPO/bin/launch.sh" --app "$DEST" --lang "$LANG_ID" --restart
fi

echo "完成: $DEST"
