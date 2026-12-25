#!/bin/bash
# Test helper: run the desktop shell on this machine's own processor inside the build root
# (KWin on a virtual screen), run the given commands in it, and copy /tmp/shots out.
# usage: native.sh 'commands run inside the session'   (screenshots: timeout 20 kwin-shot /tmp/shots/x.png)
. "$(dirname "$0")/../../build/lib.sh"
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
mount_chroot
mkdir -p "$ROOT/run/user/1000" "$ROOT/tmp/shots" "$ROOT/home/wacos"
chroot "$ROOT" chown wacos /run/user/1000 /home/wacos /tmp/shots; chmod 700 "$ROOT/run/user/1000"
rsync -a --delete "$REPO/shell/" "$ROOT/usr/share/wacos/shell/"
rsync -a "$REPO/rootfs-overlay/usr/bin/" "$ROOT/usr/bin/"
chroot "$ROOT" /usr/bin/env -i PATH=/usr/bin:/bin su wacos -s /bin/bash -c \
	"BOOTWAIT=${BOOTWAIT:-6} /usr/local/bin/wacos-devsession '(qs -p /usr/share/wacos/shell >/tmp/qs.log 2>&1 &); sleep ${SHELLWAIT:-5}; $1'"
mkdir -p /tmp/shots; cp "$ROOT"/tmp/shots/*.png /tmp/shots/ 2>/dev/null; cp "$ROOT/tmp/qs.log" /tmp/qs.log 2>/dev/null
pkill -x kwin_wayland; pkill -x qs
umount_chroot
