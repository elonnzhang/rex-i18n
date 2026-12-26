#!/usr/bin/env python3
"""列出 Rex 二进制里像界面文字、但翻译表里还没有的英文字面量。

用法:
  tools/find-untranslated.py [/Applications/Rex.app]

用途:
  Rex 更新后，用它找出新增的界面文字，再人工挑选、翻译，追加到
  zh-Hans.lproj/Localizable.strings。

原理:
  SwiftUI 的 Text("…") / Toggle("…") / Label("…") 等字面量会被编译进二进制的
  字符串表，可以用 strings 提取出来。这里用一组启发式规则过滤出"像界面文字"的行，
  并排除翻译表里已有的 key。

局限:
  Swift 把不超过 15 字节的短字符串内联在代码里，strings 提取不到
  （例如 "Back"、"General"、"Hide Sidebar"）。这类短标签只能在运行时
  通过辅助功能树（Accessibility）读取界面来发现。
"""
import os
import re
import subprocess
import sys

app = sys.argv[1] if len(sys.argv) > 1 else "/Applications/Rex.app"
repo = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
binary = os.path.join(app, "Contents", "MacOS", "Rex")
table = os.path.join(repo, "zh-Hans.lproj", "Localizable.strings")

if not os.path.isfile(binary):
    sys.exit(f"找不到 {binary}")


def unescape(s: str) -> str:
    return s.replace('\\"', '"').replace("\\n", "\n").replace("\\\\", "\\")


# 1. 翻译表里已有的 key
known = set()
with open(table, encoding="utf-8") as f:
    for line in f:
        m = re.match(r'^"((?:[^"\\]|\\.)*)" = ', line)
        if m:
            known.add(unescape(m.group(1)))

# 2. 二进制里的全部字符串
dump = subprocess.run(["strings", "-n", "3", binary], capture_output=True, text=True, check=True).stdout

# 3. 启发式过滤：像界面文字的行
reject_chars = set("/\\{}=<>_|;~`$^@[]")
noise = re.compile(r"\.swift|\.js\b|\.json|\.plist|\.sock|\.txt|https?:|com\.|://|%{public}|^\s*//", re.I)
camel = re.compile(r"[a-z][A-Z]")
mixed_alnum = re.compile(r"^(?=.*[A-Za-z])(?=.*\d)\S+$")  # 字母数字混合的 token，如 UTF8、SHA256

labels, sentences = [], []
for raw in dump.split("\n"):
    s = raw.strip()
    if not (6 <= len(s) <= 200):
        continue
    if not (s[0].isupper() or s[0] in "%“\""):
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

print(f"\n翻译表现有 {len(known)} 条。以上为候选，需人工筛选后再翻译。")
