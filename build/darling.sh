#!/bin/bash
# Install the Mac app layer (Darling) into the root filesystem at /opt/darling.
. "$(dirname "$0")/lib.sh"
# Two sources:
#  - our own build of the Darling source tree (DARLING_BUILD, made by build/darling-build.sh):
#    has the translator for Apple-silicon apps and newer fixes;
#  - otherwise the nightly packages from darlinghq (Intel Mac apps only).
DARLING_BUILD="${DARLING_BUILD:-/home/user/build/darling-build}"
TOOLROOT="${TOOLROOT:-/home/user/build/qemuroot}"
rm -rf "$ROOT/opt/darling"
if [ -f "$DARLING_BUILD/.wacos-built" ]; then
	mountpoint -q "$TOOLROOT/home/user" || { mkdir -p "$TOOLROOT/home/user"; mount --rbind /home/user "$TOOLROOT/home/user"; }
	chroot "$TOOLROOT" /usr/bin/env -i PATH=/usr/bin:/bin HOME=/root DESTDIR="$ROOT" ninja -C "$DARLING_BUILD" install >/dev/null
	( cd "$(cat "$DARLING_BUILD/.wacos-source")" && git describe --always --dirty ) > "$ROOT/opt/darling/VERSION"
	sed -i 's/$/ (WacOS build, with Apple-silicon translator)/' "$ROOT/opt/darling/VERSION"
	# The source tree does not build every Swift runtime library (they are prebuilt files on a server
	# we cannot reach) or every framework. Take the files it lacks from the nightly package; those are Intel only.
	NIGHTLY="$(ls "${DARLING_DIR:-/mnt/project-files/wacos/vendor}"/darling-*-macho.tar.xz /home/user/dl/darling/darling-*-macho.tar.xz 2>/dev/null | head -1 || true)"
	[ -n "$NIGHTLY" ] && tar -xJf "$NIGHTLY" -C "$ROOT" --no-same-owner --skip-old-files
else
	SRC="${DARLING_DIR:-/mnt/project-files/wacos/vendor}"
	[ -d "$SRC" ] || SRC=/home/user/dl/darling
	( cd "$SRC" && sha256sum -c --quiet --ignore-missing darling-*-SHA256SUMS )
	for f in "$SRC"/darling-*-host-x86_64.tar.xz "$SRC"/darling-*-macho.tar.xz; do
		tar -xJf "$f" -C "$ROOT" --no-same-owner
	done
	basename "$(ls "$SRC"/darling-*-macho.tar.xz)" | sed 's/darling-\(.*\)-macho.tar.xz/\1/' > "$ROOT/opt/darling/VERSION"
fi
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
echo "darling $(cat "$ROOT/opt/darling/VERSION") installed"
