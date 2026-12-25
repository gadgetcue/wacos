#!/usr/bin/env python3
"""Save a screenshot of the whole KWin workspace as PNG. Build and test tool only."""
import os, sys, threading
import dbus
from PIL import Image

out = sys.argv[1] if len(sys.argv) > 1 else "/tmp/shot.png"
bus = dbus.SessionBus()
shot = dbus.Interface(bus.get_object("org.kde.KWin", "/org/kde/KWin/ScreenShot2"), "org.kde.KWin.ScreenShot2")
r, w = os.pipe()
buf = bytearray()

def read():
    with os.fdopen(r, "rb") as f:
        while chunk := f.read(1 << 20):
            buf.extend(chunk)

t = threading.Thread(target=read)
t.start()
meta = shot.CaptureWorkspace({"include-cursor": dbus.Boolean(False), "native-resolution": dbus.Boolean(True)}, dbus.types.UnixFd(w))
os.close(w)
t.join()
width, height, stride = int(meta["width"]), int(meta["height"]), int(meta["stride"])
img = Image.frombuffer("RGBA", (width, height), bytes(buf), "raw", "BGRA", stride, 1)
img.convert("RGB").save(out)
print(out, width, height)
