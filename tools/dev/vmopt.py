#!/usr/bin/env python3
"""Runs inside the test VM: set options of System Settings in the person's settings file.
usage: python3 /mnt/wacos/tools/dev/vmopt.py key=json ...   (no arguments: print the options)"""
import json, os, sys
p = "/home/wacos/.config/wacos/settings.json"
d = json.load(open(p)); o = d.setdefault("opts", {})
for a in sys.argv[1:]:
    k, v = a.split("=", 1); o[k] = json.loads(v)
if sys.argv[1:]:
    tmp = p + ".new"; json.dump(d, open(tmp, "w"), indent=1); os.chown(tmp, 1000, 1000); os.replace(tmp, p)
print(json.dumps(o))
