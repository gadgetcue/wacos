#!/bin/bash
# inside chroot as user wacos: start sway headless + the notes app, then run commands from a fifo-less loop
export XDG_RUNTIME_DIR=/run/user/1000 HOME=/home/wacos
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 LIBGL_ALWAYS_SOFTWARE=1
rm -f $XDG_RUNTIME_DIR/wayland-* $XDG_RUNTIME_DIR/sway-ipc*
cat > /tmp/sway.conf <<EOC
output HEADLESS-1 resolution $((1440*${SCALE:-1}))x$((900*${SCALE:-1})) scale ${SCALE:-1} bg #6b5a4a solid_color
default_border none
for_window [app_id=".*"] floating enable
seat seat0 xcursor_theme default 24
EOC
dbus-daemon --session --address=unix:path=$XDG_RUNTIME_DIR/bus --fork >/dev/null
export DBUS_SESSION_BUS_ADDRESS=unix:path=$XDG_RUNTIME_DIR/bus
sway -c /tmp/sway.conf >/tmp/sway.log 2>&1 &
sleep 2
export WAYLAND_DISPLAY=wayland-1 QT_QPA_PLATFORM=wayland SWAYSOCK=$(ls $XDG_RUNTIME_DIR/sway-ipc.* | head -1)
rm -f /tmp/vp.fifo; mkfifo /tmp/vp.fifo; /opt/vp/vp /tmp/vp.fifo &
env | grep -E 'WAYLAND|SWAYSOCK|XDG_RUNTIME|DBUS|HOME=' > /tmp/env
WACOS_SHELL_DIR=/usr/share/wacos/shell qs -p /usr/share/wacos/shell/app-notes.qml >/tmp/qs.log 2>&1 &
sleep infinity
