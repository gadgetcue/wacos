#!/bin/bash
# Test helper: run a command as the wacos user inside the build root, with the build root as
# the real root of a private mount and process namespace (pivot_root, not chroot). The Mac
# layer needs that: it joins its server's mount namespace, which drops a chroot.
# usage: inroot.sh 'commands'        env: DPREFIX (default /home/wacos/.dprefix), AS=root
. "$(dirname "$0")/../../build/lib.sh"
N=/home/user/build/nroot
mkdir -p "$N"
mountpoint -q "$N" || mount --rbind "$ROOT" "$N"
mount --make-rslave "$N"
mountpoint -q "$N/dev" || mount --rbind /dev "$N/dev"
mountpoint -q "$N/sys" || mount --rbind /sys "$N/sys"
mountpoint -q "$N/run" || mount -t tmpfs tmpfs "$N/run"
mkdir -p "$N/.oldroot" "$N/run/user/1000"
printf '%s\n' "$1" > "$N/tmp/inroot-cmd.sh"
if [ "${AS:-wacos}" = root ]; then RUN='bash /tmp/inroot-cmd.sh'; else RUN='su wacos -s /bin/bash /tmp/inroot-cmd.sh'; fi
unshare -m -p -f --mount-proc="$N/proc" bash -c "mount --make-rprivate / && cd '$N' && pivot_root . .oldroot && exec chroot . /usr/bin/env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin HOME=/home/wacos XDG_RUNTIME_DIR=/run/user/1000 DPREFIX='${DPREFIX:-/home/wacos/.dprefix}' LC_ALL=C.UTF-8 bash -c 'umount -l /.oldroot; chown wacos /run/user/1000; chmod 700 /run/user/1000; $RUN'"
