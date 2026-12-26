#!/bin/bash
# 把 plugin-rex-i18n/init.lua 安装到 Rex 的配置文件（init.lua），并让服务端重新加载。
#
#   配置文件不存在      → 直接写入
#   已有本工具的区块    → 替换该区块（保留文件其余部分）
#   存在但没有本区块    → 追加到文件末尾
#   --remove            → 删除该区块（文件里只剩空白时连同文件一起删除）
#
# plugin-rex-i18n/init.lua 是模板，其中的 @REPO@ 会被替换成本仓库的实际路径（由本脚本所在位置推算）。
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$REPO/plugin-rex-i18n/init.lua"

# 生成填好路径的区块内容。Lua 字符串里需要转义反斜杠和双引号。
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

remove_block() {
  if [ ! -e "$DEST" ]; then echo "配置文件不存在: ${DEST}"; return 0; fi
  awk -v b="$BEGIN" -v e="$END" '
    index($0, b) { skip = 1 }
    skip && index($0, e) { skip = 0; next }
    !skip { print }
  ' "$DEST" > "$DEST.tmp"
  if [ -z "$(tr -d '[:space:]' < "$DEST.tmp")" ]; then
    rm -f "$DEST.tmp" "$DEST"
    echo "已删除 ${DEST}（里面只有 rex-i18n 区块）"
  else
    mv "$DEST.tmp" "$DEST"
    echo "已从 ${DEST} 移除 rex-i18n 区块"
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
  echo "已创建 $DEST"
elif grep -q -F -- "$BEGIN" "$DEST"; then
  # 删除旧区块（从 BEGIN 行到 END 行），再追加新区块
  awk -v b="$BEGIN" -v e="$END" '
    index($0, b) { skip = 1 }
    skip && index($0, e) { skip = 0; next }
    !skip { print }
  ' "$DEST" > "$DEST.tmp"
  render_block >> "$DEST.tmp"
  mv "$DEST.tmp" "$DEST"
  echo "已更新 $DEST 中的 rex-i18n 区块"
else
  { printf '\n\n'; render_block; } >> "$DEST"
  echo "已追加到 $DEST"
fi

echo
echo "==> rex config check"
rex config check
echo "==> rex config reload"
rex config reload
