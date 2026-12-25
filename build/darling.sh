#!/bin/bash
# Install the Mac app layer (Darling) into the root filesystem at /opt/darling.
. "$(dirname "$0")/lib.sh"
SRC="${DARLING_DIR:-/mnt/project-files/wacos/vendor}"
[ -d "$SRC" ] || SRC=/home/user/dl/darling
( cd "$SRC" && sha256sum -c --quiet --ignore-missing darling-*-SHA256SUMS )
rm -rf "$ROOT/opt/darling"
for f in "$SRC"/darling-*-host-x86_64.tar.xz "$SRC"/darling-*-macho.tar.xz; do
	tar -xJf "$f" -C "$ROOT" --no-same-owner
done
# The launcher sets up its own namespaces, which needs root for a moment.
chown root:root "$ROOT/opt/darling/bin/darling"
chmod 4755 "$ROOT/opt/darling/bin/darling"
# Let the system start Mac programs directly and know Mac file types.
mkdir -p "$ROOT/etc/binfmt.d" "$ROOT/usr/share/mime/packages" "$ROOT/usr/share/applications"
cp "$ROOT/opt/darling/lib/binfmt.d/darling.conf" "$ROOT/etc/binfmt.d/darling.conf"
cp "$ROOT"/opt/darling/share/mime/packages/*.xml "$ROOT/usr/share/mime/packages/"
cp "$ROOT"/opt/darling/share/applications/*.desktop "$ROOT/usr/share/applications/"
# Mac apps are reached through our own installer and launchers, so keep Darling's own entries out of the app list.
for f in "$ROOT"/usr/share/applications/org.darlinghq.Darling.*.desktop; do
	grep -q '^NoDisplay=' "$f" && sed -i 's/^NoDisplay=.*/NoDisplay=true/' "$f" || sed -i '/^\[Desktop Entry\]/a NoDisplay=true' "$f"
done
[ -d "$ROOT/opt/darling/share/icons" ] && cp -r "$ROOT/opt/darling/share/icons/." "$ROOT/usr/share/icons/"
mount_chroot
in_chroot update-mime-database /usr/share/mime >/dev/null 2>&1 || true
in_chroot update-desktop-database -q /usr/share/applications 2>/dev/null || true
ln -sf /opt/darling/bin/darling "$ROOT/usr/bin/darling"
basename "$(ls "$SRC"/darling-*-macho.tar.xz)" | sed 's/darling-\(.*\)-macho.tar.xz/\1/' > "$ROOT/opt/darling/VERSION"
echo "darling $(cat "$ROOT/opt/darling/VERSION") installed"
