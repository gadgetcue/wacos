#!/bin/bash
# Build a raw ext4 disk image of the root filesystem for emulator tests.
. "$(dirname "$0")/lib.sh"
OUT="${1:-/home/user/build/wacos-test.img}"
SIZE="${SIZE:-12G}"
umount_chroot
# Test images get a root shell on the serial port so the build can run checks inside the VM.
D="$ROOT/etc/systemd/system/serial-getty@ttyS0.service.d"
if [ "${DEV:-1}" = 1 ]; then
	mkdir -p "$D"
	printf '[Service]\nExecStart=\nExecStart=-/sbin/agetty --autologin root --noclear --keep-baud 115200 %%I dumb\n' > "$D/autologin.conf"
	trap 'rm -rf "$D"' EXIT
fi
rm -f "$OUT"
truncate -s "$SIZE" "$OUT"
mkfs.ext4 -q -F -L wacos-root -d "$ROOT" "$OUT"
cp -L "$ROOT/boot/vmlinuz" "$(dirname "$OUT")/vmlinuz"
cp -L "$ROOT/boot/initrd.img" "$(dirname "$OUT")/initrd.img"
ls -la "$OUT"
