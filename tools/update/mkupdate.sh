#!/bin/bash
# Make a small update package for a running WacOS (the virtual machine on the PC), so that a whole
# disk image need not be copied for every change.
# usage: tools/update/mkupdate.sh <number> <notes.md>      result: /home/user/build/out/wacos-update-<number>.tar.gz
# Inside: files/ (laid out as on the system), apply.sh, CHECK.md (what to test), packages (apt names to add).
set -e
N="$1"; NOTES="$2"
HERE="$(cd "$(dirname "$0")/../.." && pwd)"
ROOT="${ROOT:-/home/user/build/rootfs}"
W=$(mktemp -d /home/user/build/update-$N.XXXXXX)   # a fresh folder every time, so nothing stale gets packed
OUT=/home/user/build/out/wacos-update-$N.tar.gz
mkdir -p "$W/files" /home/user/build/out
# Files that belong to the live session or the installer only (auto sign-in, admin without a password) never go in.
rsync -a --delete --exclude=/etc/greetd/ --exclude=/etc/sudoers.d/ --exclude=/etc/polkit-1/ --exclude=/etc/casper.conf \
	--exclude=/etc/calamares/ --exclude=/etc/passwd --exclude=/etc/shadow --exclude=/etc/group --exclude=/etc/fstab \
	--exclude=/etc/hostname --exclude=/etc/hosts "$HERE/rootfs-overlay/" "$W/files/"
mkdir -p "$W/files/usr/share/wacos"; rsync -a --delete "$HERE/shell/" "$W/files/usr/share/wacos/shell/"
# compiled parts: window frame, glass effect, and any QML helper modules under qml/WacOS
for f in usr/lib/x86_64-linux-gnu/qt6/plugins/org.kde.kdecoration3/org.wacos.decoration.so \
         usr/lib/x86_64-linux-gnu/qt6/plugins/kwin/effects/plugins/wacosglass.so \
         usr/lib/x86_64-linux-gnu/qt6/plugins/kwin/effects/plugins/wacosgenie.so \
         usr/lib/x86_64-linux-gnu/qt6/qml/WacOS usr/lib/wacos; do
	[ -e "$ROOT/$f" ] && { mkdir -p "$W/files/$(dirname "$f")"; cp -a "$ROOT/$f" "$W/files/$(dirname "$f")/"; }
done
# packages added to build/packages.list since the last full image (base given by UPDATE_BASE, default the 0.5 tag commit)
git -C "$HERE" diff "${UPDATE_BASE:-8784872}" -- build/packages.list | grep '^+[^+]' | cut -c2- | sed 's/#.*//' | tr -s ' \n' '\n' | grep -E '^[a-z0-9][a-z0-9.+-]+$' > "$W/packages" || true
cp "$NOTES" "$W/CHECK.md"; cp "$HERE/tools/update/apply.sh" "$W/apply.sh"; echo "$N" > "$W/files/usr/share/wacos/update-level"; echo "VERSION=0.5+update$N" > "$W/VERSION"
tar -C "$W" -czf "$OUT" .
ls -l "$OUT"; sha256sum "$OUT" > "$OUT.sha256"
