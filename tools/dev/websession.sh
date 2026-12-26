#!/bin/bash
# Run a command inside the web test folder (an Ubuntu folder of the image's release with the
# shell runtime and the web engine) under a headless Wayland desktop, so the Web app can be
# started and photographed on the build machine:
#   tools/dev/websession.sh start            start the headless desktop (1440x900; WEBSCALE=2 for sharp pictures)
#   tools/dev/websession.sh run <command>    run a command in it
#   tools/dev/websession.sh shot <file.png>  take a picture of the screen
#   tools/dev/websession.sh click <x> <y> [right]     press a mouse button at a point (also: move, drag, scroll)
#   tools/dev/websession.sh key <wtype arguments>     type text or keys, e.g. key -M ctrl -k t -m ctrl
#   tools/dev/websession.sh stop
R="${WEBROOT:-/home/user/build/browserroot}"
for m in proc sys dev dev/pts; do mountpoint -q "$R/$m" || mount --bind "/$m" "$R/$m"; done
mountpoint -q "$R/home/user" || { mkdir -p "$R/home/user"; mount --rbind /home/user "$R/home/user"; }
mkdir -p "$R/tmp/xdg" && chmod 700 "$R/tmp/xdg"
ENVS="HOME=/home/user/build/webhome XDG_RUNTIME_DIR=/tmp/xdg PATH=/usr/bin:/bin WAYLAND_DISPLAY=wayland-1 SWAYSOCK=/tmp/xdg/sway.sock LC_ALL=C.UTF-8 QT_QPA_PLATFORM=wayland LIBGL_ALWAYS_SOFTWARE=1"
mkdir -p /home/user/build/webhome
inr() { chroot "$R" /usr/bin/env -i $ENVS "$@"; }
case "$1" in
start)
	cat > "$R/tmp/sway.conf" <<'CONF'
output HEADLESS-1 mode MODE scale SCALE bg BGFILE fill #6a5a8c
default_border none
floating_modifier Mod4
for_window [app_id=".*"] floating enable, resize set 1440 900, move position 0 0
focus_follows_mouse no
CONF
	sc="${WEBSCALE:-1}"
	sed -i "s#BGFILE#${WEBBG:-/home/user/build/wall.jpg}#; s#MODE#$((1440 * sc))x$((900 * sc))#; s#SCALE#$sc#" "$R/tmp/sway.conf"
	inr env WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 sway -c /tmp/sway.conf >"$R/tmp/sway.log" 2>&1 &
	sleep 2; inr swaymsg -t get_outputs | grep -m1 name
	# a mouse and a keyboard that stay connected (see tools/dev/webinput/pointer.py)
	HERE="$(cd "$(dirname "$0")" && pwd)"
	rm -f "$R/tmp/xdg/pointer"; inr python3 "$HERE/webinput/pointer.py" /tmp/xdg/pointer >"$R/tmp/pointer.log" 2>&1 &
	inr wtype -s 86400000 -k Shift_L >/dev/null 2>&1 & ;;
run) shift; inr "$@" ;;
shot) inr grim "/home/user/build/shots/$(basename "$2")" && echo "/home/user/build/shots/$(basename "$2")" ;;
click|move|drag|scroll|press|release) echo "$*" > "$R/tmp/xdg/pointer"; sleep 0.4 ;;
key) shift; inr wtype "$@" ;;
stop) inr swaymsg exit ;;
esac
