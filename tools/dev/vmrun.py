#!/usr/bin/env python3
"""Run a shell command as root inside the test VM over its serial console and print the output."""
import socket, sys, time, re
cmd = sys.argv[1]; timeout = float(sys.argv[2]) if len(sys.argv) > 2 else 60
s = socket.socket(socket.AF_UNIX); s.connect("/home/user/build/serial.sock"); s.settimeout(1)
mark = "__WDONE%d__" % int(time.time())
s.sendall(("\n stty -echo cols 250 2>/dev/null; export TERM=dumb; " + cmd + " ; echo " + mark[:7] + mark[7:] + "$?\n").encode())
buf = b""; end = time.time() + timeout
while time.time() < end:
    try:
        d = s.recv(65536)
    except socket.timeout:
        continue
    if not d: break
    buf += d
    if re.search((mark + r"\d+").encode(), buf): break
t = buf.decode("utf-8", "replace")
t = re.sub(r"\x1b\][^\x07\x1b]*(\x07|\x1b\\)", "", t); t = re.sub(r"\x1b\[[0-9;?]*[a-zA-Z]", "", t)
i = t.find(mark[:7] + mark[7:] + "$?"); t = t[i + len(mark) + 2:] if i >= 0 else t
print(t.replace("\r", "").strip())
