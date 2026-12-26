#!/bin/bash
# Apply a WacOS update package. Run as root in the folder the package was unpacked into:
#   mkdir u && tar -xzf wacos-update-N.tar.gz -C u && cd u && sudo bash apply.sh
set -e
[ "$(id -u)" = 0 ] || { echo "run with sudo"; exit 1; }
cd "$(dirname "$0")"
if [ -s packages ]; then
	missing=""; for p in $(cat packages); do dpkg -s "$p" >/dev/null 2>&1 || missing="$missing $p"; done
	[ -n "$missing" ] && { apt-get update -qq || true; apt-get install -y --no-install-recommends $missing || echo "PACKAGES NOT INSTALLED:$missing (no network?)"; }
fi
cp -a files/. /
# boot screen: make the WacOS theme the default and put it in the start-up image (installed systems only)
if [ -f /usr/share/plymouth/themes/wacos/wacos.plymouth ]; then
	update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth /usr/share/plymouth/themes/wacos/wacos.plymouth 200 >/dev/null
	update-alternatives --set default.plymouth /usr/share/plymouth/themes/wacos/wacos.plymouth >/dev/null
	grep -q ' / overlay' /proc/mounts || update-initramfs -u >/dev/null 2>&1 || echo "start-up image not rebuilt"
fi
# reload: the window manager re-reads its plugins, the desktop shell restarts by itself
pkill -x qs || true
echo "update $(cat /usr/share/wacos/update-level) applied. Sign out and in again (or restart) to load the new window frame."
