#!/bin/bash
# Build everything: base system, Mac app layer, WacOS files, then the bootable ISO.
# Needs root on an Ubuntu or Debian machine with debootstrap, rsync, cargo, squashfs-tools,
# xorriso and grub (grub-pc-bin, grub-efi-amd64-bin, mtools).
set -euo pipefail
cd "$(dirname "$0")"
bash bootstrap.sh
bash darling.sh        # needs the Darling packages, see the script
bash configure.sh
bash mkiso.sh "$@"
