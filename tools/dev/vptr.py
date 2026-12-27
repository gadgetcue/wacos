#!/usr/bin/env python3
"""A pointer for the headless test session: stays connected to the compositor as a virtual pointer and
takes commands on a named pipe. Build and test tool only.
Commands, one per line:  m X Y (move to)   d B (button down, B = 1 left, 3 right)   u B (button up)   s N (scroll N steps)"""
import os, socket, struct, sys, time

fifo, W, H = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
sock = socket.socket(socket.AF_UNIX)
sock.connect(os.path.join(os.environ["XDG_RUNTIME_DIR"], os.environ.get("WAYLAND_DISPLAY", "wayland-1")))

def send(obj, op, payload=b""):
    sock.sendall(struct.pack("<IHH", obj, op, 8 + len(payload)) + payload)

def string(s):
    b = s.encode() + b"\0"
    return struct.pack("<I", len(b)) + b + b"\0" * (-len(b) % 4)

send(1, 1, struct.pack("<I", 2))            # wl_display.get_registry -> object 2
time.sleep(0.4)
data = sock.recv(65536)
name = None
while len(data) >= 8:
    obj, op, size = struct.unpack("<IHH", data[:8])
    body = data[8:size]; data = data[size:]
    if obj == 2 and op == 0:
        n, ln = struct.unpack("<II", body[:8])
        if body[8:8 + ln - 1].decode() == "zwlr_virtual_pointer_manager_v1":
            name = n
if name is None:
    sys.exit("no virtual pointer support")
send(2, 0, struct.pack("<I", name) + string("zwlr_virtual_pointer_manager_v1") + struct.pack("<II", 1, 3))
send(3, 0, struct.pack("<II", 0, 4))        # create_virtual_pointer(seat none) -> object 4
now = lambda: int(time.monotonic() * 1000) & 0xffffffff
BTN = {"1": 0x110, "3": 0x111, "2": 0x112}
if not os.path.exists(fifo):
    os.mkfifo(fifo)
while True:
    with open(fifo) as f:
        for line in f:
            p = line.split()
            if not p:
                continue
            if p[0] == "m":
                send(4, 1, struct.pack("<IIIII", now(), int(p[1]), int(p[2]), W, H))
            elif p[0] in "du":
                send(4, 2, struct.pack("<III", now(), BTN[p[1]], 1 if p[0] == "d" else 0))
            elif p[0] == "s":
                send(4, 3, struct.pack("<IIi", now(), 0, int(float(p[1]) * 15 * 256)))
            elif p[0] == "q":
                sys.exit(0)
            send(4, 4)                      # frame
