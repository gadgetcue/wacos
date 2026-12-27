#!/bin/bash
# Run the whole desktop shell on the build machine under a headless Wayland desktop (sway, software
# rendering), to photograph it and click on it without the emulator. Glass blur is not drawn there.
#   tools/dev/shellsession.sh start          start the desktop and the shell (SCALE=2 for sharp pictures)
#   tools/dev/shellsession.sh sync           copy shell/ in again and restart the shell
#   tools/dev/shellsession.sh ipc <target> <function> [args]    e.g. ipc widgets gallery
#   tools/dev/shellsession.sh shot <file.png>
#   tools/dev/shellsession.sh click <x> <y> [right] | move <x> <y> | drag <x1> <y1> <x2> <y2> | scroll <dy>
#   tools/dev/shellsession.sh key <wtype arguments>
#   tools/dev/shellsession.sh run <command>  |  log  |  stop
# The test folder needs: quickshell sway grim wtype python3-pywayland, and the virtual pointer
# bindings in /opt/vp (see tools/dev/webinput/pointer.py).
R="${ROOT:-/home/user/build/rootfs}"
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
for m in proc sys dev dev/pts dev/shm; do mountpoint -q "$R/$m" || mount --bind "/$m" "$R/$m"; done
mkdir -p "$R/tmp/xdg" "$R/home/wacos" "$R/usr/share/wacos/shell" /home/user/build/shots
chroot "$R" chown -R wacos /tmp/xdg /home/wacos; chmod 700 "$R/tmp/xdg"
ENVS="HOME=/home/wacos USER=wacos XDG_RUNTIME_DIR=/tmp/xdg PATH=/usr/bin:/bin WAYLAND_DISPLAY=wayland-1 SWAYSOCK=/tmp/xdg/sway.sock LC_ALL=C.UTF-8 QT_QPA_PLATFORM=wayland LIBGL_ALWAYS_SOFTWARE=1 VP_PROTOCOLS=/opt/vp ${TZ:+TZ=$TZ}"
[ -s "$R/tmp/xdg/bus.addr" ] && ENVS="$ENVS DBUS_SESSION_BUS_ADDRESS=$(cut -d, -f1 "$R/tmp/xdg/bus.addr")"
inr() { chroot "$R" /usr/bin/env -i $ENVS setpriv --reuid 1000 --regid 1000 --clear-groups "$@"; }
copy() { rsync -a --delete "$REPO/shell/" "$R/usr/share/wacos/shell/"; rsync -a "$REPO/rootfs-overlay/usr/bin/" "$R/usr/bin/"; }
shell() { inr sh -c 'pkill -x qs; sleep 0.5; qs -p /usr/share/wacos/shell >/tmp/qs.log 2>&1 &'; sleep "${SHELLWAIT:-6}"; }
case "$1" in
start)
	copy; sc="${SCALE:-1}"
	printf 'output HEADLESS-1 mode %sx%s scale %s bg #23314f solid_color\ndefault_border none\nfocus_follows_mouse no\n' $((${WIDTH:-1440} * sc)) $((${HEIGHT:-900} * sc)) "$sc" > "$R/tmp/sway.conf"
	inr env WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 sway -c /tmp/sway.conf >"$R/tmp/sway.log" 2>&1 &
	sleep 2
	inr dbus-daemon --session --fork --print-address > "$R/tmp/xdg/bus.addr" # for the services the shell asks about
	ENVS="$ENVS DBUS_SESSION_BUS_ADDRESS=$(cut -d, -f1 "$R/tmp/xdg/bus.addr")"
	rm -f "$R/tmp/xdg/pointer"; inr python3 /opt/vp/pointer.py /tmp/xdg/pointer >"$R/tmp/pointer.log" 2>&1 &
	inr wtype -s 86400000 -k Shift_L >/dev/null 2>&1 &
	shell ;;
sync) copy; shell ;;
ipc) shift; inr qs -p /usr/share/wacos/shell ipc call "$@" ;;
run) shift; inr "$@" ;;
shot) inr grim "/tmp/shot.png" && cp "$R/tmp/shot.png" "$2" && echo "$2" ;;
click|move|drag|scroll|press|release) pgrep -f "/opt/vp/pointer.py" >/dev/null || { echo "no session: run start first" >&2; exit 1; }; echo "$*" > "$R/tmp/xdg/pointer"; sleep 0.4 ;;
key) shift; inr wtype -s 200 "$@" ;; # the first key of a new virtual keyboard is lost without the wait
log) grep -v "^$" "$R/tmp/qs.log" | tail -"${2:-30}" ;;
stop) inr swaymsg exit; pkill -x qs ;;
esac
