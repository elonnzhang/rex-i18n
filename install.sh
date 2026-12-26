#!/bin/bash
# rex-i18n 一键安装：构建多语言版 Rex 副本，并安装 Rex 命令面板动作。
#
#   ./install.sh                   构建副本 + 安装 Rex 动作
#   ./install.sh --launch          同上，并以简体中文启动一个副本实例
#   ./install.sh --lang ja --launch
#   ./install.sh --no-actions      只构建副本，不安装 Rex 动作
#   ./install.sh --uninstall       退出并删除副本、移除 Rex 动作（不影响正式版）
#
# 不会改动 /Applications/Rex.app、系统语言设置或正式版的配置。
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
    *) echo "未知参数: $1" >&2; usage; exit 2 ;;
  esac
done

step() { printf '\n==> %s\n' "$1"; }

if [ "$DO_UNINSTALL" -eq 1 ]; then
  step "退出副本实例"
  [ -d "$DEST" ] && "$REPO/bin/launch.sh" --app "$DEST" --quit || echo "副本不存在，跳过"
  step "删除副本 $DEST"
  rm -rf "$DEST"
  if command -v rex >/dev/null 2>&1; then
    step "移除 Rex 动作"
    "$REPO/bin/install-rex-actions.sh" --remove
  else
    echo "找不到 rex 命令，请手动删除 ~/.config/rex/init.lua 里标记为 rex-i18n 的区块"
  fi
  printf '\n完成。正式版 Rex 未受影响。\n'
  exit 0
fi

# ---------- 预检 ----------
step "预检"
[ "$(uname -s)" = "Darwin" ] || { echo "只支持 macOS" >&2; exit 1; }
[ -d "$SOURCE/Contents/MacOS" ] || { echo "找不到 Rex: $SOURCE（可用 --source 指定）" >&2; exit 1; }
echo "Rex 版本: $(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$SOURCE/Contents/Info.plist" 2>/dev/null || echo '?')，翻译表适配: $(cat "$REPO/REX-VERSION" 2>/dev/null || echo '?')"
if [ "$DO_ACTIONS" -eq 1 ]; then
  if command -v rex >/dev/null 2>&1; then
    echo "rex 命令: $(command -v rex)"
  else
    echo "找不到 rex 命令，将跳过 Rex 动作的安装（之后可运行 bin/install-rex-actions.sh）"
    DO_ACTIONS=0
  fi
fi

# ---------- 构建副本 ----------
step "构建副本"
# shellcheck disable=SC2086
"$REPO/bin/localize.sh" --source "$SOURCE" --dest "$DEST"

# ---------- 安装 Rex 动作 ----------
if [ "$DO_ACTIONS" -eq 1 ]; then
  step "安装 Rex 动作到 ~/.config/rex/init.lua"
  "$REPO/bin/install-rex-actions.sh"
fi

# ---------- 启动 ----------
if [ "$DO_LAUNCH" -eq 1 ]; then
  step "以 ${LANG_ID} 启动副本"
  "$REPO/bin/launch.sh" --app "$DEST" --lang "$LANG_ID"
fi

# ---------- 总结 ----------
cat <<EOF

完成。
  副本:        $DEST
  可用语言:    $("$REPO/bin/launch.sh" --app "$DEST" --list | cut -f1 | tr '\n' ' ')
  启动:        $REPO/bin/launch.sh --lang <语言>      （几种语言可以同时运行）
  退出:        在副本里按 ⌘Q，或 $REPO/bin/launch.sh --quit
EOF
if [ "$DO_ACTIONS" -eq 1 ]; then
  cat <<EOF
  Rex 动作:    命令面板里的 "Rex i18n: 启动多语言副本…"（⌥⌘I）、"…重建…"（⇧⌥⌘I）、"…退出…"
EOF
fi
echo "  注意:        副本与正式版共用设置，不要在副本里改选项。"
