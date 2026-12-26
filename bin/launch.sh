#!/bin/bash
# 以指定语言启动已构建好的多语言版 Rex 副本（不重新构建）。
# 不同语言可以同时运行：每种语言各是一个进程，互不影响。
set -euo pipefail

APP="$HOME/Applications/Rex-i18n.app"
LANG_ID="zh-Hans"
DO_RESTART=0
DO_LIST=0
DO_QUIT=0
# 只匹配"可执行文件完整路径 + 空格"开头的进程；不用子串匹配，以免误杀命令行里恰好含有该路径的 shell
EXE_PATTERN="^$APP/Contents/MacOS/Rex "
instances() { pgrep -f "$EXE_PATTERN" || true; }

usage() {
  cat <<EOF
用法: $0 [--lang 语言] [--app 副本.app] [--restart]
       $0 --list
  --lang     启动语言（默认 zh-Hans），例如: zh-Hans zh-Hant ja ko
  --app      已构建的副本路径（默认 ~/Applications/Rex-i18n.app）
  --restart  先结束这个副本的所有运行实例，再启动
  --quit     结束这个副本的所有运行实例（不影响正式版）
  --list     列出副本里可用的语言：ID <Tab> 显示名（供 Rex 动作等外部调用）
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
    *) echo "未知参数: $1" >&2; usage; exit 2 ;;
  esac
done

if [ "$DO_QUIT" -eq 1 ]; then
  OLD="$(instances)"
  if [ -z "$OLD" ]; then echo "没有运行中的实例"; exit 0; fi
  # shellcheck disable=SC2086
  kill -TERM $OLD
  echo "已结束实例: $OLD"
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
  echo "副本里没有语言 $LANG_ID，可用: $(cd "$APP/Contents/Resources" && ls -d *.lproj | sed 's/\.lproj$//' | tr '\n' ' ')" >&2
  exit 1
}

if [ "$DO_RESTART" -eq 1 ]; then
  OLD="$(instances)"
  if [ -n "$OLD" ]; then
    echo "    结束旧实例: $OLD"
    # shellcheck disable=SC2086
    kill -TERM $OLD
    sleep 2
  fi
fi

# -AppleLanguages 写在启动参数里，只对这个进程生效；-SUEnableAutomaticChecks NO 关闭该进程的 Sparkle 自动更新检查。
open -n -a "$APP" --args -AppleLanguages "($LANG_ID)" -SUEnableAutomaticChecks NO
sleep 3
echo "已以 ${LANG_ID} 启动 $(basename "$APP")，PID: $(instances | tr '\n' ' ')"
