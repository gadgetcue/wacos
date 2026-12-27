#!/usr/bin/env python3
"""Writes shell/lib/Emoji.js from the Unicode character names in Python's own tables."""
import json, os, unicodedata

def span(*pairs):
    out = []
    for p in pairs:
        a, b = (p, p) if isinstance(p, int) else p
        out += range(a, b + 1)
    return out

GROUPS = [
    ("Smileys & People", "smile", span((0x1F600, 0x1F64F), (0x1F910, 0x1F92F), (0x1F970, 0x1F97A), (0x1FAE0, 0x1FAE8), (0x1F440, 0x1F450), (0x1F466, 0x1F487), (0x1F90C, 0x1F90F), (0x1F918, 0x1F91F), (0x1F930, 0x1F93A), (0x1F9D0, 0x1F9DF), (0x1FAF0, 0x1FAF8), 0x270A, 0x270B, 0x270C)),
    ("Animals & Nature", "leaf", span((0x1F400, 0x1F43F), (0x1F980, 0x1F9AE), (0x1FAB0, 0x1FABD), (0x1F330, 0x1F344), (0x1F308, 0x1F30C), (0x1F319, 0x1F31F), 0x2600, 0x2601, 0x26C5, 0x2744, 0x26A1, 0x1F525, 0x1F4A7, 0x1F30A)),
    ("Food & Drink", "cup", span((0x1F345, 0x1F37F), (0x1F950, 0x1F96F), (0x1F9C0, 0x1F9CB), (0x1FAD0, 0x1FADB), 0x2615)),
    ("Activity", "games", span((0x1F380, 0x1F3CF), (0x1F93C, 0x1F93E), (0x1F945, 0x1F94F), 0x26BD, 0x26BE, 0x26F3, 0x26F7, 0x26F9)),
    ("Travel & Places", "globe", span((0x1F680, 0x1F6C5), (0x1F3D4, 0x1F3F0), (0x1F30D, 0x1F310), (0x1F6F3, 0x1F6FC), 0x2708, 0x26F5, 0x26FA, 0x26EA, 0x26F2, 0x26F4, 0x231A, 0x23F0, 0x23F3)),
    ("Objects", "bulb", span((0x1F4A0, 0x1F4FF), (0x1F50A, 0x1F50F), (0x1F510, 0x1F52E), (0x1F9F0, 0x1F9FF), (0x1FA70, 0x1FA7C), (0x1FA90, 0x1FAA8), 0x2328, 0x2709, 0x270F, 0x2702, 0x26CF, 0x2699)),
    ("Symbols", "heart", span(0x2764, (0x1F493, 0x1F49F), 0x2728, 0x2705, 0x274C, 0x2753, 0x2757, 0x2B50, 0x2B55, 0x26A0, 0x267B, 0x2714, 0x2716, (0x2648, 0x2653), (0x1F7E0, 0x1F7EB), (0x1F534, 0x1F53D), 0x25B6, 0x23F8, 0x23F9, 0x2139, 0x1F4AF, 0x1F6AB)),
]
FLAGS = "AE AR AT AU BD BE BR CA CH CL CN CO CZ DE DK EG ES ET FI FR GB GH GR HK HU ID IE IL IN IQ IR IS IT JM JO JP KE KR KW LB LK MA MX MY NG NL NO NP NZ PE PH PK PL PT QA RO RS RU SA SE SG TH TR TW UA UG US UY VE VN ZA".split()
FLAG_NAMES = dict(zip(FLAGS, "United Arab Emirates|Argentina|Austria|Australia|Bangladesh|Belgium|Brazil|Canada|Switzerland|Chile|China|Colombia|Czechia|Germany|Denmark|Egypt|Spain|Ethiopia|Finland|France|United Kingdom|Ghana|Greece|Hong Kong|Hungary|Indonesia|Ireland|Israel|India|Iraq|Iran|Iceland|Italy|Jamaica|Jordan|Japan|Kenya|South Korea|Kuwait|Lebanon|Sri Lanka|Morocco|Mexico|Malaysia|Nigeria|Netherlands|Norway|Nepal|New Zealand|Peru|Philippines|Pakistan|Poland|Portugal|Qatar|Romania|Serbia|Russia|Saudi Arabia|Sweden|Singapore|Thailand|Turkey|Taiwan|Ukraine|Uganda|United States|Uruguay|Venezuela|Vietnam|South Africa".split("|")))

seen, groups = set(), []
for title, icon, points in GROUPS:
    items = []
    for cp in points:
        ch = chr(cp)
        name = unicodedata.name(ch, "")
        if not name or cp in seen or "MODIFIER" in name or "SELECTOR" in name:
            continue
        seen.add(cp)
        items.append([ch + ("\ufe0f" if cp < 0x1F000 else ""), name.lower()])
    groups.append({"name": title, "icon": icon, "items": items})
flags = [["".join(chr(0x1F1E6 + ord(c) - 65) for c in code), "flag " + FLAG_NAMES[code].lower()] for code in FLAGS]
groups.append({"name": "Flags", "icon": "flag", "items": flags})
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "shell", "lib", "Emoji.js")
with open(out, "w") as f:
    f.write("// Made by tools/emoji.py from the Unicode names. Do not edit by hand.\n.pragma library\n\nvar groups = " + json.dumps(groups, ensure_ascii=False, separators=(",", ":")) + "\n")
print(sum(len(g["items"]) for g in groups), "emoji")
