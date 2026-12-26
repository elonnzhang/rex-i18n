#!/usr/bin/env python3
"""Generate the zh-Hant (Traditional Chinese, Taiwan terminology) table from zh-Hans.

Method: terms that need a specific translation are first protected with placeholders (OpenCC merges some
distinct Simplified terms, e.g. both 拷贝 and 复制 become 複製), then the text is converted with OpenCC s2twp
(Simplified -> Traditional with Taiwan phrases), and finally the placeholders are restored to the chosen terms.

Usage:
  tools/zh-hant-from-zh-hans.py            # write locales/zh-Hant.lproj/Localizable.strings
  tools/zh-hant-from-zh-hans.py --diff     # only show differences against the existing file

Dependency (a throwaway venv is recommended so the system Python is untouched):
  python3 -m venv /tmp/opencc-venv && /tmp/opencc-venv/bin/pip install opencc-python-reimplemented
  /tmp/opencc-venv/bin/python tools/zh-hant-from-zh-hans.py
"""
import os
import re
import sys

try:
    from opencc import OpenCC
except ImportError:
    sys.exit("opencc is required: pip install opencc-python-reimplemented")

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(ROOT, "locales", "zh-Hans.lproj", "Localizable.strings")
DST = os.path.join(ROOT, "locales", "zh-Hant.lproj", "Localizable.strings")

# (Simplified term, Taiwan Traditional rendering). Order matters: longer phrases first.
TERMS = [
    # --- operations ---
    ("拷贝", "拷貝"),                 # Copy（macOS 台灣用「拷貝」）
    ("复制", "複製"),                 # Duplicate
    ("撤销", "還原"),                 # Undo
    ("还原", "回復"),                 # Revert / Restore
    ("恢复", "回復"),
    ("粘贴", "貼上"),
    ("保存", "儲存"),
    ("存储", "儲存"),
    ("删除", "刪除"),
    ("移除", "移除"),
    ("添加", "加入"),
    ("新建", "新增"),
    ("打开", "開啟"),
    ("关闭", "關閉"),
    ("重命名", "重新命名"),
    ("最小化", "縮到最小"),
    ("退出", "結束"),
    ("运行", "執行"),
    ("选中", "選取"),
    ("选区", "選取範圍"),
    ("卸载", "解除安裝"),
    ("安装", "安裝"),
    ("下载", "下載"),
    ("加载", "載入"),
    ("录制", "錄製"),
    ("自定义", "自訂"),
    ("覆盖", "覆寫"),
    ("调试", "偵錯"),
    ("全选", "全選"),
    ("搜索", "搜尋"),
    ("查找", "尋找"),
    ("筛选", "篩選"),
    ("登录", "登入"),
    # --- terminology ---
    ("快捷键", "快速鍵"),
    ("终端", "終端機"),
    ("会话", "工作階段"),
    ("分屏", "分割"),
    ("高亮", "強調"),
    ("高光", "反光"),
    ("密钥", "金鑰"),
    ("命令", "指令"),
    ("进程", "處理程序"),
    ("程序", "程式"),
    ("设备", "裝置"),
    ("用二维码", "用 QR Code"),
    ("二维码", "QR Code"),
    ("回退到", "改用"),
    ("回退字体", "備用字型"),
    ("回退", "備用"),
    ("扩展", "擴充"),
    ("映射", "對應"),
    ("权限", "權限"),
    ("弹窗", "彈出式視窗"),
    ("字号", "字級"),
    ("字体", "字型"),
    ("字面", "字體"),
    ("字符", "字元"),
    ("图标", "圖示"),
    ("剪贴板", "剪貼簿"),
    ("个人文件夹", "個人專屬檔案夾"),
    ("文件夹", "資料夾"),
    ("列表", "清單"),
    ("布局", "版面配置"),
    ("调色板", "調色盤"),
    ("链接", "連結"),
    ("通配符", "萬用字元"),
    ("子域名", "子網域"),
    ("扬声器", "喇叭"),
    ("驱动", "驅動程式"),
    ("引导", "導覽"),
    ("后台", "背景"),
    ("角标", "標記"),
    ("空闲", "閒置"),
    ("帧", "影格"),
    ("滚动", "捲動"),
    ("弹出", "彈出式"),
    ("菜单栏", "選單列"),
    ("工具栏", "工具列"),
    ("标题栏", "標題列"),
    ("侧栏", "側邊欄"),
    ("远程", "遠端"),
    ("窗口", "視窗"),
    ("集成", "整合"),
    ("用户", "使用者"),
    ("账号", "帳號"),
    ("服务器", "伺服器"),
    ("客户端", "用戶端"),
    ("网络", "網路"),
    ("鼠标", "滑鼠"),
    ("光标", "游標"),
    ("默认", "預設"),
    ("界面", "介面"),
    ("在线", "上線"),
    ("连接", "連線"),
    ("应用", "套用"),
]
# Translate 标签 as 分頁 (tab) only when the key contains "tab"; "Tags" stays 標籤.
TAB_TERMS = [("标签栏", "分頁列"), ("标签", "分頁")]


def protect(value: str, extra=TERMS):
    mapping = []
    for i, (src, dst) in enumerate(extra):
        token = f"@@{i}@@"
        if src in value:
            mapping.append((token, dst))
            value = value.replace(src, token)
    return value, mapping


def convert_line(line: str, cc) -> str:
    m = re.match(r'^("((?:[^"\\]|\\.)*)" = ")(.*)(";)$', line.rstrip("\n"))
    if not m:
        return cc.convert(line).replace("簡體中文", "繁體中文") if line.strip() else line
    head, key, value, tail = m.group(1), m.group(2), m.group(3), m.group(4)
    value, mapping = protect(value, TAB_TERMS if "tab" in key.lower() else [])
    value, mapping2 = protect(value)
    mapping += mapping2
    value = cc.convert(value)
    for token, dst in mapping:
        value = value.replace(token, dst)
    value = value.replace("這臺", "這部")
    value = re.sub(r"“([^”]*)”", r"「\1」", value)   # Taiwan uses corner quotes
    # Put a space between Chinese and Latin text (as in zh-Hans)
    value = re.sub(r"([\u4e00-\u9fff])([A-Za-z0-9])", r"\1 \2", value)
    value = re.sub(r"([A-Za-z0-9])([\u4e00-\u9fff])", r"\1 \2", value)
    return f"{head}{value}{tail}\n"


def main():
    diff_only = "--diff" in sys.argv
    cc = OpenCC("s2twp")
    with open(SRC, encoding="utf-8") as f:
        out = [convert_line(l, cc) for l in f]
    text = "".join(out)
    if diff_only:
        old = open(DST, encoding="utf-8").read() if os.path.exists(DST) else ""
        if old == text:
            print("zh-Hant is up to date")
        else:
            import difflib
            sys.stdout.writelines(difflib.unified_diff(old.splitlines(True), text.splitlines(True), "zh-Hant(old)", "zh-Hant(new)"))
        return
    os.makedirs(os.path.dirname(DST), exist_ok=True)
    with open(DST, "w", encoding="utf-8") as f:
        f.write(text)
    print(f"Wrote {DST} ({sum(1 for l in out if ' = ' in l)} strings)")


if __name__ == "__main__":
    main()
