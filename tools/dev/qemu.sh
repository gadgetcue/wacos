#!/bin/bash
# Test helper: run QEMU. If a newer QEMU is installed in $QEMUROOT (an Ubuntu 26.10 folder made with
# debootstrap --include=qemu-system-x86), use that one: QEMU 8.2 mis-emulates some AVX2 code that the
# software renderer generates, which crashes the desktop in emulation only.
QR="${QEMUROOT:-/home/user/build/qemuroot}"
if [ -x "$QR/usr/bin/qemu-system-x86_64" ]; then
	mkdir -p "$QR/home/user"
	mountpoint -q "$QR/home/user" || mount --rbind /home/user "$QR/home/user"
	mountpoint -q "$QR/dev" || mount --bind /dev "$QR/dev"
	mountpoint -q "$QR/proc" || mount -t proc proc "$QR/proc"
	exec chroot "$QR" qemu-system-x86_64 "$@"
fi
exec qemu-system-x86_64 "$@"
