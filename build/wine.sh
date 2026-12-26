#!/bin/bash
# Replace Ubuntu's Wine 10 with WineHQ's staging build (pinned), which has the installer fixes big Windows apps need.
# WINE_VER picks the version; a release candidate is used only when asked for.
. "$(dirname "$0")/lib.sh"
VER="${WINE_VER:-11.23~stonking-1}"
mount_chroot
in_chroot bash -c "
set -e
dpkg --add-architecture i386
install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://dl.winehq.org/wine-builds/winehq.key -o /etc/apt/keyrings/winehq-archive.key
printf 'Types: deb\nURIs: https://dl.winehq.org/wine-builds/ubuntu\nSuites: stonking\nComponents: main\nArchitectures: amd64 i386\nSigned-By: /etc/apt/keyrings/winehq-archive.key\n' > /etc/apt/sources.list.d/winehq.sources
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y --install-recommends winehq-staging=$VER wine-staging=$VER wine-staging-amd64=$VER wine-staging-i386=$VER >/dev/null
apt-mark hold winehq-staging wine-staging wine-staging-amd64 wine-staging-i386 >/dev/null
wine --version
"
rc=$?
umount_chroot
exit $rc
