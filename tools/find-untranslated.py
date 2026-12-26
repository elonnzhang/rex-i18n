#!/usr/bin/env python3
"""找出 Rex 里尚未翻译的界面文字。两种模式：

  tools/find-untranslated.py            # 默认：解析「设置搜索索引」，精确列出设置项
  tools/find-untranslated.py --all      # 宽泛模式：列出二进制里所有像界面文字的字面量
  tools/find-untranslated.py --all /path/to/Rex.app

用途：Rex 更新后，用它找出新增的界面文字，人工筛选、翻译后追加到
zh-Hans.lproj/Localizable.strings。

原理：
  * 设置搜索索引在二进制里有固定格式，连续几行分别是：
        标题（可选） → 设置 ID → 说明（以句号结尾） → 关键词（以 "setting preference" 结尾）
    据此可以精确提取每个设置项的标题和说明。
  * SwiftUI 的 Text("…") / Toggle("…") / Label("…") 等字面量会被编译进字符串表，
    可用 strings 提取；宽泛模式用启发式规则过滤。

局限：
  Swift 把不超过 15 字节的短字符串内联在代码里，strings 提取不到
  （例如 "Back"、"General"、"Hide Sidebar"）。这类短标签只能在运行时
  通过辅助功能树（Accessibility）读取界面来发现。
"""
import os
import re
import subprocess
import sys

argv = sys.argv[1:]
lang = argv[argv.index("--lang") + 1] if "--lang" in argv else "zh-Hans"
args = [a for i, a in enumerate(argv) if not a.startswith("--") and not (i and argv[i - 1] == "--lang")]
mode_all = "--all" in argv
app = args[0] if args else "/Applications/Rex.app"
repo = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
binary = os.path.join(app, "Contents", "MacOS", "Rex")
table = os.path.join(repo, "locales", f"{lang}.lproj", "Localizable.strings")
if not os.path.isfile(table):
    sys.exit(f"没有语言 {lang}，可用: " + " ".join(sorted(d[:-6] for d in os.listdir(os.path.join(repo, "locales")) if d.endswith(".lproj"))))

if not os.path.isfile(binary):
    sys.exit(f"找不到 {binary}")


def unescape(s: str) -> str:
    return s.replace('\\"', '"').replace("\\n", "\n").replace("\\\\", "\\")


known = set()
with open(table, encoding="utf-8") as f:
    for line in f:
        m = re.match(r'^"((?:[^"\\]|\\.)*)" = ', line)
        if m:
            known.add(unescape(m.group(1)))

lines = subprocess.run(["strings", "-n", "3", binary], capture_output=True, text=True, check=True).stdout.split("\n")
is_id = re.compile(r"^[a-zA-Z][a-zA-Z0-9]*(\.[a-zA-Z0-9-]+)+$")

if not mode_all:
    # ---- 精确模式：解析设置搜索索引 ----
    entries = []  # (id, title, description)
    for n, line in enumerate(lines):
        if not line.endswith(" setting preference"):
            continue
        desc, title, sid = "", "", ""
        i = n - 1
        if i >= 0 and lines[i].endswith("."):
            desc, i = lines[i], i - 1
        if i >= 0 and is_id.match(lines[i]):
            sid, i = lines[i], i - 1
        if i >= 0 and lines[i][:1].isupper() and not lines[i].endswith(".") and not is_id.match(lines[i]):
            title = lines[i]
        entries.append((sid, title, desc))

    todo = [e for e in entries if (e[1] and e[1] not in known) or (e[2] and e[2] not in known)]
    print(f"设置索引共 {len(entries)} 项，其中 {len(todo)} 项的标题或说明尚未翻译：\n")
    for sid, title, desc in todo:
        marks = []
        if title and title not in known:
            marks.append("标题")
        if desc and desc not in known:
            marks.append("说明")
        print(f"[{'/'.join(marks)}] {sid}")
        if title:
            print(f"    {title}")
        if desc:
            print(f"    {desc}")
    sys.exit(0)

# ---- 宽泛模式：启发式过滤 ----
reject_chars = set('/\\{}=<>_|;~`$^@[]":')
noise = re.compile(r"\.swift|\.js\b|\.json|\.plist|\.sock|\.txt|https?:|com\.|://|%{public}|^\s*//", re.I)
camel = re.compile(r"[a-z][A-Z]")
mixed_alnum = re.compile(r"^(?=.*[A-Za-z])(?=.*\d)\S+$")  # 字母数字混合的 token，如 UTF8、SHA256

labels, sentences = [], []
for raw in lines:
    s = raw.strip()
    if not (6 <= len(s) <= 200):
        continue
    if not (s[0].isupper() or s[0] in "%“"):
        continue
    if any(c in reject_chars for c in s):
        continue
    if noise.search(s):
        continue
    tokens = s.split()
    if len(tokens) < 2 and not s.endswith("."):
        continue
    if any(camel.search(t) or mixed_alnum.match(t) for t in tokens):
        continue
    if unescape(s) in known:
        continue
    (sentences if s.endswith(".") else labels).append(s)

for title, items in (("说明文字（以句号结尾）", sorted(set(sentences))), ("标签 / 短语", sorted(set(labels)))):
    print(f"\n===== {title}: {len(set(items))} 条 =====")
    for s in items:
        print(s)

print(f"\n{lang} 翻译表现有 {len(known)} 条。以上为候选，需人工筛选后再翻译。")
