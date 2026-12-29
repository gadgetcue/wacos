#!/bin/bash
# Build the bootable WacOS ISO (live system + installer) from the root filesystem.
. "$(dirname "$0")/lib.sh"
VERSION="${VERSION:-0.5}"
OUT="${1:-/home/user/build/out/wacos-$VERSION-amd64.iso}"
WORK=/home/user/build/iso
umount_chroot
rm -rf "$WORK"; mkdir -p "$WORK/casper" "$WORK/boot/grub" "$WORK/.disk" "$(dirname "$OUT")"

cp -L "$ROOT/boot/vmlinuz" "$WORK/casper/vmlinuz"
cp -L "$ROOT/boot/initrd.img" "$WORK/casper/initrd"
echo "WacOS $VERSION amd64 ($(date -u +%Y%m%d))" > "$WORK/.disk/info"
du -sx --block-size=1 "$ROOT" | cut -f1 > "$WORK/casper/filesystem.size"

# The system itself, compressed. Build-only leftovers are left out.
mksquashfs "$ROOT" "$WORK/casper/filesystem.squashfs" -noappend -comp zstd -Xcompression-level "${ZLEVEL:-15}" -b 1M \
	-wildcards -e 'proc/*' 'sys/*' 'dev/*' 'run/*' 'tmp/*' 'var/cache/apt/archives/*.deb' 'var/lib/apt/lists/*' \
	'usr/sbin/policy-rc.d' 'etc/apt/apt.conf.d/90wacos-lean' 'usr/local/bin/wacos-devsession' 'usr/local/bin/kwin-shot' \
	'root/.bash_history' 'root/.cache' 'var/log/*.log' 'etc/systemd/system/serial-getty@ttyS0.service.d' \
	'home/wacos/.cache' 'home/wacos/.config' 'home/wacos/.local' 'home/wacos/.darling*' 'home/wacos/.dprefix*' \
	'home/wacos/Applications' 'home/wacos/Downloads/*' 'home/wacos/Trash/*' 'root/.ssh' '.oldroot' >/dev/null   # what tests on the build machine leave in the live user's home

cat > "$WORK/boot/grub/grub.cfg" <<EOF
set timeout=5
set default=0
insmod all_video
insmod gfxterm
terminal_output gfxterm
set menu_color_normal=white/black
set menu_color_highlight=black/light-gray

menuentry "WacOS $VERSION (try or install)" {
	linux /casper/vmlinuz boot=casper quiet splash ---
	initrd /casper/initrd
}
menuentry "WacOS $VERSION (safe graphics)" {
	linux /casper/vmlinuz boot=casper nomodeset ---
	initrd /casper/initrd
}
EOF
# Checksums that the live system verifies at boot.
( cd "$WORK" && find . -type f ! -name md5sum.txt ! -path "./boot/grub/*" -print0 | xargs -0 md5sum > md5sum.txt )
grub-mkrescue -o "$OUT" "$WORK" -- -volid "WACOS_${VERSION//./_}" >/dev/null 2>&1
( cd "$(dirname "$OUT")" && sha256sum "$(basename "$OUT")" > "$(basename "$OUT").sha256" )
ls -la "$OUT"
