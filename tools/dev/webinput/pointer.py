#!/usr/bin/python3
# A mouse for the headless test desktop (tools/dev/websession.sh). It stays connected, so that
# the desktop has a pointer at all, and takes orders from a pipe, one per line:
#   move X Y | press [right|middle] | release [right|middle] | click X Y [right|middle] | scroll DY | drag X1 Y1 X2 Y2
# The protocol bindings are generated once with:
#   python3 -m pywayland.scanner -i /usr/share/wayland/wayland.xml wlr-virtual-pointer-unstable-v1.xml -o protocols
import os, sys, time
sys.path.insert(0, os.environ.get("VP_PROTOCOLS", "/home/user/build/vp"))
from pywayland.client import Display
from protocols.wlr_virtual_pointer_unstable_v1 import ZwlrVirtualPointerManagerV1

W, H = int(os.environ.get("VP_W", 1440)), int(os.environ.get("VP_H", 900))
BUTTON = {"left": 0x110, "right": 0x111, "middle": 0x112}
fifo = sys.argv[1]
display = Display()
display.connect()
found = {}
registry = display.get_registry()
registry.dispatcher["global"] = lambda reg, name, iface, version: found.update({iface: (name, version)})
display.roundtrip()
name, version = found["zwlr_virtual_pointer_manager_v1"]
pointer = registry.bind(name, ZwlrVirtualPointerManagerV1, 1).create_virtual_pointer(None)
display.roundtrip()

def now(): return int(time.monotonic() * 1000) & 0xffffffff
def move(x, y): pointer.motion_absolute(now(), int(x), int(y), W, H); pointer.frame(); display.roundtrip()
def button(which, down): pointer.button(now(), BUTTON[which], 1 if down else 0); pointer.frame(); display.roundtrip()

if not os.path.exists(fifo): os.mkfifo(fifo)
while True:
    with open(fifo) as f:
        for line in f:
            p = line.split()
            if not p: continue
            try:
                if p[0] == "move": move(p[1], p[2])
                elif p[0] == "press": button(p[1] if len(p) > 1 else "left", True)
                elif p[0] == "release": button(p[1] if len(p) > 1 else "left", False)
                elif p[0] == "click":
                    b = p[3] if len(p) > 3 else "left"
                    move(p[1], p[2]); time.sleep(0.08); button(b, True); time.sleep(0.06); button(b, False)
                elif p[0] == "drag":
                    x1, y1, x2, y2 = map(float, p[1:5]); move(x1, y1); time.sleep(0.08); button("left", True)
                    for i in range(1, 13): move(x1 + (x2 - x1) * i / 12, y1 + (y2 - y1) * i / 12); time.sleep(0.03)
                    time.sleep(0.1); button("left", False)
                elif p[0] == "scroll":
                    pointer.axis(now(), 0, float(p[1])); pointer.frame(); display.roundtrip()
            except Exception as e:
                print("pointer:", e, file=sys.stderr)
