#!/usr/bin/env python3
"""Mark entries of BUG_AUDIT.md after reading a file.

  mark.py <path> [line=mark:note]...    every entry of the file becomes "ok" except those given by line
                                        (mark is bug, fixed or unsure; a line with several entries takes all)
  mark.py <path> A-B                    only the entries between these lines become "ok"
"""
import re
import sys
from pathlib import Path

doc = Path(__file__).resolve().parents[2] / "BUG_AUDIT.md"
path, rest = sys.argv[1], sys.argv[2:]
special, spans = {}, []
for a in rest:
    if m := re.match(r"(\d+)=(\w+)(?::(.*))?$", a, re.S):
        special[int(m[1])] = (m[2], (m[3] or "").replace("|", "/"))
    else:
        lo, hi = a.split("-")
        spans.append((int(lo), int(hi)))
out, here, hit, used = [], False, 0, set()
for line in doc.read_text().split("\n"):
    if line.startswith("### "):
        here = line[4:].split(" (")[0] == path
    elif here and (m := re.match(r"\| (.+?) \| (\d+) \| (\w+) \|(.*)\|$", line)):
        n = int(m[2])
        if n in special:
            line = f"| {m[1]} | {n} | {special[n][0]} | {special[n][1]} |"
            used.add(n)
            hit += 1
        elif (not spans or any(lo <= n <= hi for lo, hi in spans)) and m[3] == "unchecked":
            line = f"| {m[1]} | {n} | ok |  |"
            hit += 1
    out.append(line)
doc.write_text("\n".join(out))
if hit == 0:
    sys.exit(f"no entry marked in {path}")
for n in set(special) - used:
    # A bug outside any listed entry (a binding, say): add a row for it.
    text = doc.read_text()
    head = text.index(f"### {path} (")
    end = text.find("\n### ", head + 4)
    end = len(text) if end < 0 else end
    row = f"| (line {n}) | {n} | {special[n][0]} | {special[n][1]} |"
    doc.write_text(text[:end].rstrip("\n") + "\n" + row + "\n" + text[end:])
