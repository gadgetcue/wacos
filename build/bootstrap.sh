#!/bin/bash
# Step 1: make the base root filesystem (Ubuntu 26.10 minimal) and install the packages
# in packages.list. Safe to run again: it only adds what is missing.
. "$(dirname "$0")/lib.sh"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
if [ ! -x "$ROOT/usr/bin/apt-get" ]; then
	mkdir -p "$ROOT"
	debootstrap --variant=minbase --components=main,restricted,universe,multiverse "$SUITE" "$ROOT" "$MIRROR"
fi
cat > "$ROOT/etc/apt/sources.list" <<EOF
deb $MIRROR $SUITE main restricted universe multiverse
deb $MIRROR $SUITE-updates main restricted universe multiverse
deb $MIRROR $SUITE-security main restricted universe multiverse
EOF
# Keep the image small: only what packages really need.
printf 'APT::Install-Recommends "false";\nAPT::Install-Suggests "false";\n' > "$ROOT/etc/apt/apt.conf.d/90wacos-lean"
mount_chroot
# Services must not start inside the build folder (mkiso.sh leaves this file out of the image).
printf '#!/bin/sh\nexit 101\n' > "$ROOT/usr/sbin/policy-rc.d"; chmod +x "$ROOT/usr/sbin/policy-rc.d"
in_chroot apt-get update -q
# shellcheck disable=SC2046
in_chroot apt-get install -y $(grep -v '^#' "$HERE/build/packages.list" | tr '\n' ' ')
in_chroot apt-get clean
umount_chroot
echo "base system ready in $ROOT"
