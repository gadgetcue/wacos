#!/usr/bin/env python3
"""List every source file and every function in it, for BUG_AUDIT.md.

  inventory.py            write BUG_AUDIT.md, keeping the marks and notes already there
  inventory.py --count    print how many entries have each mark

A "function" is a named function, a signal or key handler with a block body, or a computed property block
(QML and JS), a def (Python), a shell function, or a C++ definition. A script with code outside its
functions also gets a "(top level)" entry. Generated files and third-party code are left out.
"""
import ast
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SKIP = re.compile(r"^(docs/|tools/audit/)|(^|/)(Icons|WorldMap|Emoji)\.js$")


def kind(path: str) -> str:
    if SKIP.search(path):
        return ""
    for ext in (".qml", ".js", ".py", ".sh", ".cpp", ".h", ".c"):
        if path.endswith(ext):
            return ext
    if path.startswith(("rootfs-overlay/usr/bin/", "rootfs-overlay/usr/libexec/", "tools/", "build/")):
        first = (ROOT / path).read_bytes()[:80].split(b"\n")[0]
        if first.startswith(b"#!"):
            return ".py" if b"python" in first else ".sh"
    return ""


def qml(text):
    out = []
    for n, line in enumerate(text.split("\n"), 1):
        if line.lstrip().startswith("//"):
            continue
        for m in re.finditer(r"\bfunction\s+(\w+)\s*\(|\b((?:Keys\.|Component\.)?on[A-Z]\w*)\s*:\s*(?:\(?[\w, ]*\)?\s*=>\s*)?\{|\bproperty\s+[\w<>]+\s+(\w+)\s*:\s*\{|^\s*(\w+)\s*(?:=|:)\s*(?:async\s*)?(?:function\s*\(|\([\w, ]*\)\s*=>\s*\{)", line):
            name = m.group(1) or m.group(2) or m.group(3) or m.group(4)
            out.append((n, name))
        # methods hung on a prototype, and arrow functions kept in a name
        for m in re.finditer(r"\b\w+\.prototype\.(\w+)\s*=\s*(?:async\s*)?function|\b(?:const|let|var)\s+(\w+)\s*=\s*(?:async\s*)?(?:\([^()]*\)|\w+)\s*=>", line):
            out.append((n, m.group(1) or m.group(2)))
    return out


def py(text):
    tree = ast.parse(text)
    out = [(node.lineno, node.name) for node in ast.walk(tree) if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef))]
    plain = (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef, ast.Import, ast.ImportFrom, ast.Assign)
    if any(not isinstance(n, plain) and not (isinstance(n, ast.Expr) and isinstance(n.value, ast.Constant)) for n in tree.body):
        out.append((1, "(top level)"))
    return sorted(out)


def sh(text):
    out = [(n, m.group(1)) for n, line in enumerate(text.split("\n"), 1) if (m := re.match(r"\s*([A-Za-z_]\w*)\s*\(\)\s*\{", line))]
    return [(1, "(top level)")] + out


def cpp(text):
    out = []
    for n, line in enumerate(text.split("\n"), 1):
        m = re.match(r"^(?!\s|//|#)[\w:<>,\*&~ ]*?\b([A-Za-z_~][\w:~]*)\s*\([^;]*$", line)
        if m and m.group(1) not in ("if", "for", "while", "switch"):
            out.append((n, m.group(1)))
    return out


def scan():
    files = subprocess.run(["git", "ls-files", "-co", "--exclude-standard"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.split("\n")
    for path in sorted(files):
        k = kind(path) if path and (ROOT / path).is_file() and not (ROOT / path).is_symlink() else ""
        if not k:
            continue
        text = (ROOT / path).read_text(errors="replace")
        found = qml(text) if k in (".qml", ".js") else py(text) if k == ".py" else sh(text) if k == ".sh" else cpp(text)
        yield path, found or [(1, "(whole file)")]


def old_marks():
    marks, path = {}, ""
    try:
        for line in (ROOT / "BUG_AUDIT.md").read_text().split("\n"):
            if line.startswith("### "):
                path = line[4:].split(" (")[0]
            elif m := re.match(r"\| (.+?) \| \d+ \| (\w+) \|(.*)\|$", line):
                marks.setdefault((path, m.group(1)), []).append((m.group(2), m.group(3).strip()))
    except OSError:
        pass
    return marks


def main():
    marks = old_marks()
    if sys.argv[1:] == ["--count"]:
        total = {}
        for rows in marks.values():
            for mark, _ in rows:
                total[mark] = total.get(mark, 0) + 1
        print(total, sum(total.values()))
        return
    head = []
    try:
        head = (ROOT / "BUG_AUDIT.md").read_text().split("\n## Functions\n")[0].rstrip().split("\n")
    except OSError:
        head = ["# Bug audit", ""]
    body = []
    for path, found in scan():
        body.append(f"\n### {path} ({len(found)})\n\n| function | line | mark | note |\n|---|---|---|---|")
        seen = {}
        for line, name in found:
            i = seen[name] = seen.get(name, -1) + 1
            rows = marks.get((path, name), [])
            mark, note = rows[i] if i < len(rows) else ("unchecked", "")
            body.append(f"| {name} | {line} | {mark} | {note} |")
        # rows added by hand for a bug outside any listed function
        for (at, name), rows in marks.items():
            if at == path and name.startswith("(line "):
                body.extend(f"| {name} | {name[6:-1]} | {mark} | {note} |" for mark, note in rows)
    (ROOT / "BUG_AUDIT.md").write_text("\n".join(head) + "\n\n## Functions\n" + "\n".join(body) + "\n")


main()
