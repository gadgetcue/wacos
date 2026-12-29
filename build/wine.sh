#!/bin/bash
# Replace Ubuntu's Wine 10 with WineHQ's staging build (pinned), which has the installer fixes big Windows apps need.
# WINE_VER picks the version; a release candidate is used only when asked for.
. "$(dirname "$0")/lib.sh"
VER="${WINE_VER:-11.23~stonking-1}"
mount_chroot
trap umount_chroot EXIT   # a failed step must not leave /dev and /proc mounted in the image folder
in_chroot bash -c "
set -e
dpkg --add-architecture i386
install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://dl.winehq.org/wine-builds/winehq.key -o /etc/apt/keyrings/winehq-archive.key
printf 'Types: deb\nURIs: https://dl.winehq.org/wine-builds/ubuntu\nSuites: stonking\nComponents: main\nArchitectures: amd64 i386\nSigned-By: /etc/apt/keyrings/winehq-archive.key\n' > /etc/apt/sources.list.d/winehq.sources
apt-get update -qq
apt-cache depends wine-staging=$VER | grep Depends | head -5
DEBIAN_FRONTEND=noninteractive apt-get remove -y wine wine64 >/dev/null 2>&1 || true
DEBIAN_FRONTEND=noninteractive apt-get install -y --install-recommends winehq-staging=$VER wine-staging=$VER >/dev/null
DEBIAN_FRONTEND=noninteractive apt-get autoremove -y >/dev/null 2>&1 || true
apt-mark hold winehq-staging wine-staging >/dev/null
# the commands live in /opt/wine-staging/bin; make sure they are on the path
for b in /opt/wine-staging/bin/*; do [ -e /usr/bin/\$(basename \$b) ] || ln -s \$b /usr/bin/\$(basename \$b); done
wine --version
"
