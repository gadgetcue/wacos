#!/usr/bin/env python3
"""Take a screenshot of the test VM through QMP, or send keys/mouse. Build and test tool only."""
import json, socket, sys, subprocess, os
S = "/home/user/build/qmp.sock"
def qmp(cmds):
    s = socket.socket(socket.AF_UNIX); s.connect(S); f = s.makefile("rw")
    f.readline(); out = []
    for c in [{"execute": "qmp_capabilities"}] + cmds:
        f.write(json.dumps(c) + "\n"); f.flush()
        while True:
            r = json.loads(f.readline())
            if "return" in r or "error" in r: out.append(r); break
    return out
if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "shot":
        ppm = "/home/user/build/vmshot.ppm"  # a path QEMU sees the same way when it runs from its own folder
        print(qmp([{"execute": "screendump", "arguments": {"filename": ppm}}])[-1])
        subprocess.run(["convert", ppm, a[1]], check=True)
    elif a[0] == "key":   # e.g. key meta_l-spc
        keys = [{"type": "qcode", "data": k} for k in a[1].split("-")]
        print(qmp([{"execute": "send-key", "arguments": {"keys": keys}}])[-1])
    elif a[0] == "move" or a[0] == "click":  # absolute pixels on a 1440x900 screen
        x, y = int(a[1]), int(a[2]); W, H = int(os.environ.get("XRES", 1440)), int(os.environ.get("YRES", 900))
        ev = [{"type": "abs", "data": {"axis": "x", "value": x * 32767 // W}}, {"type": "abs", "data": {"axis": "y", "value": y * 32767 // H}}]
        cmds = [{"execute": "input-send-event", "arguments": {"events": ev}}]
        if a[0] == "click":
            b = a[3] if len(a) > 3 else "left"
            for down in (True, False):
                cmds.append({"execute": "input-send-event", "arguments": {"events": [{"type": "btn", "data": {"down": down, "button": b}}]}})
        print(qmp(cmds)[-1])
    elif a[0] == "type":
        m = {" ": "spc", ".": "dot", "-": "minus", "/": "slash", "\n": "ret"}
        for ch in a[1]:
            keys = [{"type": "qcode", "data": m.get(ch, ch.lower())}]
            if ch.isupper():
                keys.insert(0, {"type": "qcode", "data": "shift"})
            qmp([{"execute": "send-key", "arguments": {"keys": keys}}])
