#!/bin/bash
# Put NVIDIA's driver in the image as packages, not installed. /usr/libexec/wacos-nvidia-setup installs them at
# start-up only on a computer that has a supported NVIDIA card, so every other computer (and virtual machine)
# keeps the plain open drivers. The kernel modules are Ubuntu's own signed builds, so they load with Secure Boot on.
# Licence: NVIDIA lets its Linux driver be redistributed unmodified; the packages are Ubuntu's (restricted) as they are.
. "$(dirname "$0")/lib.sh"
VER="${NVIDIA_VER:-620}"
POOL="$ROOT/usr/share/wacos/nvidia/pool"
mount_chroot
KVER=$(ls "$ROOT/lib/modules" | sort -V | tail -1)
in_chroot bash -c "apt-get update -qq; apt-get clean; apt-get install -y --download-only --no-install-recommends nvidia-driver-$VER-open linux-modules-nvidia-$VER-open-$KVER libnvidia-gl-$VER:amd64 nvidia-utils-$VER >/dev/null" || { umount_chroot; echo "download failed" >&2; exit 1; }
mkdir -p "$POOL"
find "$POOL" -name '*.deb' -delete
mv "$ROOT"/var/cache/apt/archives/*.deb "$POOL/"
echo "$VER" > "$ROOT/usr/share/wacos/nvidia/version"
umount_chroot
echo "NVIDIA $VER packages for kernel $KVER: $(ls "$POOL" | wc -l) files, $(du -sh "$POOL" | cut -f1)"
