#!/bin/bash
# host: (re)start the session
R=/home/user/build/rootfs
. /home/user/wacos/build/lib.sh; set +e
pkill -x qs; pkill -x sway; pkill -f "sleep infinity"; sleep 0.5
mount_chroot; mountpoint -q $R/dev/shm || mount -t tmpfs -o mode=1777 tmpfs $R/dev/shm
chroot $R id wacos >/dev/null 2>&1 || chroot $R useradd -m -u 1000 wacos
mkdir -p $R/run/user/1000 $R/tmp/shots $R/usr/share/wacos; chroot $R chown wacos /run/user/1000 /tmp/shots; chmod 700 $R/run/user/1000
rm -rf $R/usr/share/wacos/shell; cp -a /home/user/wacos/shell $R/usr/share/wacos/shell
cp -a /home/user/wacos/rootfs-overlay/usr/bin/. $R/usr/bin/
cp /home/user/build/t/session.sh $R/tmp/session.sh; chmod +x $R/tmp/session.sh
[ -n "${WIPE:-}" ] && rm -rf $R/home/wacos/.local/share/wacos
(chroot $R /usr/bin/env -i PATH=/usr/bin:/bin SCALE=${SCALE:-1} su wacos -s /bin/bash -c /tmp/session.sh >/dev/null 2>&1 &)
sleep ${WAIT:-6}; cat $R/tmp/qs.log | grep -v "^$" | tail -${LOGN:-15}
