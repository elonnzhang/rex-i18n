#!/bin/bash
# 把 rex/init.lua 安装到 Rex 的配置文件（init.lua），并让服务端重新加载。
#
#   配置文件不存在      → 直接复制
#   已有本工具的区块    → 替换该区块（保留文件其余部分）
#   存在但没有本区块    → 追加到文件末尾
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$REPO/rex/init.lua"

if [ -n "${REX_CONFIG:-}" ]; then
  DEST="$REX_CONFIG"
elif [ -n "${XDG_CONFIG_HOME:-}" ]; then
  DEST="$XDG_CONFIG_HOME/rex/init.lua"
else
  DEST="$HOME/.config/rex/init.lua"
fi

BEGIN='-- >>> rex-i18n begin'
END='-- <<< rex-i18n end'

mkdir -p "$(dirname "$DEST")"
if [ ! -e "$DEST" ]; then
  cp "$SRC" "$DEST"
  echo "已创建 $DEST"
elif grep -q -F -- "$BEGIN" "$DEST"; then
  # 删除旧区块（从 BEGIN 行到 END 行），再追加新区块
  awk -v b="$BEGIN" -v e="$END" '
    index($0, b) { skip = 1 }
    skip && index($0, e) { skip = 0; next }
    !skip { print }
  ' "$DEST" > "$DEST.tmp"
  cat "$SRC" >> "$DEST.tmp"
  mv "$DEST.tmp" "$DEST"
  echo "已更新 $DEST 中的 rex-i18n 区块"
else
  { printf '\n\n'; cat "$SRC"; } >> "$DEST"
  echo "已追加到 $DEST"
fi

echo
echo "==> rex config check"
rex config check
echo "==> rex config reload"
rex config reload
