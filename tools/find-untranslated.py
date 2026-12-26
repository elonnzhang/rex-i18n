#!/usr/bin/env python3
"""Find UI strings in Rex that have not been translated yet. Two modes:

  tools/find-untranslated.py            # default: parse the Settings search index and list settings exactly
  tools/find-untranslated.py --all      # broad mode: list every literal in the binary that looks like UI text
  tools/find-untranslated.py --all /path/to/Rex.app

Purpose: after a Rex update, use it to find new UI strings; review, translate and append them to
zh-Hans.lproj/Localizable.strings。

How it works:
  * The Settings search index has a fixed layout in the binary; consecutive lines are:
        title (optional) -> settings ID -> description (ends with a period) -> keywords (end with "setting preference")
    This makes it possible to extract the title and description of every setting exactly.
  * SwiftUI literals such as Text("…"), Toggle("…") and Label("…") are compiled into the string table
    and can be extracted with strings; broad mode filters them with heuristics.

Limitations:
  Swift stores strings of 15 bytes or less inline in the code, where strings cannot find them
  (e.g. "Back", "General", "Hide Sidebar"). Such short labels can only be found at runtime
  by reading the UI through the accessibility tree.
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
    sys.exit(f"No such language: {lang}; available: " + " ".join(sorted(d[:-6] for d in os.listdir(os.path.join(repo, "locales")) if d.endswith(".lproj"))))

if not os.path.isfile(binary):
    sys.exit(f"Not found: {binary}")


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
    # ---- exact mode: parse the Settings search index ----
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
    print(f"Settings index has {len(entries)} items; {len(todo)} have an untranslated title or description:\n")
    for sid, title, desc in todo:
        marks = []
        if title and title not in known:
            marks.append("title")
        if desc and desc not in known:
            marks.append("description")
        print(f"[{'/'.join(marks)}] {sid}")
        if title:
            print(f"    {title}")
        if desc:
            print(f"    {desc}")
    sys.exit(0)

# ---- broad mode: heuristic filtering ----
reject_chars = set('/\\{}=<>_|;~`$^@[]":')
noise = re.compile(r"\.swift|\.js\b|\.json|\.plist|\.sock|\.txt|https?:|com\.|://|%{public}|^\s*//", re.I)
camel = re.compile(r"[a-z][A-Z]")
mixed_alnum = re.compile(r"^(?=.*[A-Za-z])(?=.*\d)\S+$")  # tokens mixing letters and digits, e.g. UTF8, SHA256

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

for title, items in (("Sentences (ending with a period)", sorted(set(sentences))), ("Labels / phrases", sorted(set(labels)))):
    print(f"\n===== {title}: {len(set(items))} =====")
    for s in items:
        print(s)

print(f"\nThe {lang} table currently has {len(known)} strings. The list above is candidates; review before translating.")
