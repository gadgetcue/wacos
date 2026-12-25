# Shared helpers for the WacOS build scripts.
set -euo pipefail
ROOT="${ROOT:-/home/user/build/rootfs}"
SUITE=stonking
MIRROR=http://archive.ubuntu.com/ubuntu

mount_chroot() {
	mountpoint -q "$ROOT/proc" || mount -t proc proc "$ROOT/proc"
	mountpoint -q "$ROOT/sys" || mount -t sysfs sys "$ROOT/sys"
	mountpoint -q "$ROOT/dev" || mount --bind /dev "$ROOT/dev"
	mountpoint -q "$ROOT/dev/pts" || mount -t devpts devpts "$ROOT/dev/pts"
	mountpoint -q "$ROOT/run" || mount -t tmpfs tmpfs "$ROOT/run"
	# /etc/resolv.conf in the image points into /run, so give the build a copy there.
	mkdir -p "$ROOT/run/systemd/resolve"
	cp -L /etc/resolv.conf "$ROOT/run/systemd/resolve/stub-resolv.conf"
	cp -L /etc/resolv.conf "$ROOT/run/systemd/resolve/resolv.conf"
}

umount_chroot() {
	for m in run dev/pts dev sys proc; do
		mountpoint -q "$ROOT/$m" && umount -l "$ROOT/$m" || true
	done
}

in_chroot() {
	chroot "$ROOT" /usr/bin/env -i HOME=/root TERM=xterm PATH=/usr/sbin:/usr/bin:/sbin:/bin \
		DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8 \
		${https_proxy:+https_proxy=$https_proxy} ${HTTPS_PROXY:+HTTPS_PROXY=$HTTPS_PROXY} "$@"
}
