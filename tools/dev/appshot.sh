#!/bin/bash
# Test helper: run built-in apps on this machine's own processor in a small Ubuntu folder, under a
# headless compositor (sway, software drawing), and save screenshots. Build and test tool only.
# usage: appshot.sh '<commands run inside the session>'
#   inside: app <name> [args]   start shell/app-<name>.qml        shot <file>   save /tmp/shots/<file>.png
#           click X Y | rclick X Y | dclick X Y | move X Y | drag X1 Y1 X2 Y2 | scroll X Y N
#           key <keysym> | keys <modifier> <keysym> | type '<text>'
# The folder: debootstrap --variant=minbase stonking $ROOT, plus quickshell sway grim wtype wlrctl and the qml modules.
ROOT="${ROOT:-/home/user/build/testroot}"
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
for m in proc sys dev dev/pts; do mountpoint -q "$ROOT/$m" || mount --bind "/$m" "$ROOT/$m"; done
mountpoint -q "$ROOT/run" || mount -t tmpfs tmpfs "$ROOT/run"
mountpoint -q "$ROOT/dev/shm" || mount -t tmpfs -o mode=1777 tmpfs "$ROOT/dev/shm"
chroot "$ROOT" id wacos >/dev/null 2>&1 || chroot "$ROOT" useradd -m -s /bin/bash wacos
mkdir -p "$ROOT/run/user/1000" "$ROOT/tmp/shots" "$ROOT/usr/share/wacos"; rm -f "$ROOT"/tmp/shots/*.png
chroot "$ROOT" chown -R wacos /run/user/1000 /tmp/shots; chmod 700 "$ROOT/run/user/1000"
rsync -a --delete "$REPO/shell/" "$ROOT/usr/share/wacos/shell/"
rsync -a "$REPO/rootfs-overlay/usr/" "$ROOT/usr/"
cp "$REPO/tools/dev/vptr.py" "$ROOT/tmp/vptr.py"; rm -f "$ROOT/tmp/vptr.fifo"
cat > "$ROOT/tmp/sway.conf" <<CONF
output HEADLESS-1 resolution ${W:-1440}x${H:-900} bg ${BG:-#2a4d7a} solid_color
default_border none
default_floating_border none
for_window [app_id=".*"] floating enable
focus_follows_mouse no
CONF
cat > "$ROOT/tmp/session.sh" <<'SH'
export XDG_RUNTIME_DIR=/run/user/1000 HOME=/home/wacos WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 LIBGL_ALWAYS_SOFTWARE=1
export XDG_SESSION_TYPE=wayland LANG=C.UTF-8
rm -f $XDG_RUNTIME_DIR/wayland-*
dbus-daemon --session --address=unix:path=$XDG_RUNTIME_DIR/bus --fork >/dev/null
export DBUS_SESSION_BUS_ADDRESS=unix:path=$XDG_RUNTIME_DIR/bus
sway -c /tmp/sway.conf >/tmp/sway.log 2>&1 &
sleep 2
export WAYLAND_DISPLAY=wayland-1 QT_QPA_PLATFORM=wayland SWAYSOCK=$(ls $XDG_RUNTIME_DIR/sway-ipc.* | head -1)
export WACOS_SHELL_DIR=/usr/share/wacos/shell
app() { n=$1; shift; (WACOS_ARGS="$*" qs -p /usr/share/wacos/shell/app-$n.qml >>/tmp/qs-$n.log 2>&1 &); sleep ${APPWAIT:-4}; }
shot() { grim /tmp/shots/$1.png; }
python3 /tmp/vptr.py /tmp/vptr.fifo ${W:-1440} ${H:-900} & sleep 0.6
ptr() { echo "$*" > /tmp/vptr.fifo; sleep 0.06; }
move() { ptr m $1 $2; sleep 0.1; }
click() { move $1 $2; ptr d 1; ptr u 1; sleep ${CLICKWAIT:-0.6}; }
rclick() { move $1 $2; ptr d 3; ptr u 3; sleep 0.6; }
dclick() { move $1 $2; ptr d 1; ptr u 1; ptr d 1; ptr u 1; sleep 0.6; }
drag() { move $1 $2; ptr d 1; for i in 1 2 3 4 5 6; do move $(( $1 + ($3 - $1) * i / 6 )) $(( $2 + ($4 - $2) * i / 6 )); done; ptr u 1; sleep 0.5; }
scroll() { move $1 $2; ptr s $3; sleep 0.4; }
key() { wtype -k Shift_L -s 40 -k "$1"; sleep 0.3; }   # the first key of a new virtual keyboard is often lost
keys() { wtype -M "$1" -k "$2" -m "$1"; sleep 0.3; }
type() { wtype -d 15 "$1"; sleep 0.3; }
SH
echo "$1" >> "$ROOT/tmp/session.sh"
printf 'ptr q; pkill -x qs; swaymsg -q exit; sleep 0.3; pkill -x dbus-daemon; exit 0\n' >> "$ROOT/tmp/session.sh"
rm -f "$ROOT"/tmp/qs-*.log
chroot "$ROOT" /usr/bin/env -i PATH=/usr/bin:/bin su wacos -s /bin/bash -c "bash /tmp/session.sh"
mkdir -p /tmp/shots; cp "$ROOT"/tmp/shots/*.png /tmp/shots/ 2>/dev/null
cat "$ROOT"/tmp/qs-*.log 2>/dev/null | grep -v "^  *$" | grep -i "warn\|error\|fail" | grep -v "BackgroundEffect\|blur" | head -${LOGLINES:-25}
exit 0
