#!/bin/bash
# Apply a WacOS update package. Run as root in the folder the package was unpacked into:
#   mkdir u && tar -xzf wacos-update-N.tar.gz -C u && cd u && sudo bash apply.sh
set -e
[ "$(id -u)" = 0 ] || { echo "run with sudo"; exit 1; }
cd "$(dirname "$0")"
if [ -s packages ]; then
	missing=""; for p in $(cat packages); do dpkg -s "$p" >/dev/null 2>&1 || missing="$missing $p"; done
	[ -n "$missing" ] && { export DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a; dpkg --configure -a --force-confold </dev/null || true; apt-get update -qq || true; apt-get install -y --no-install-recommends -o Dpkg::Options::=--force-confold $missing </dev/null || echo "PACKAGES NOT INSTALLED:$missing (no network?)"; }
fi
# The package is usually unpacked by an ordinary user, so its files carry that user's name. Nothing copied onto the
# system may keep it: copy without owners (root becomes the owner), and put right every path this or an earlier
# package (1 to 4 kept the wrong owner) could have touched.
# The running desktop shell reloads itself when its files change, and a half-copied set of files fails to load
# ("X is not a type"). Hold it still while copying; it is restarted below.
pkill -STOP -x qs 2>/dev/null || true
trap 'pkill -KILL -x qs 2>/dev/null || true' EXIT
cp -a --no-preserve=ownership files/. /
(cd files && find . -mindepth 1 -print0) | while IFS= read -r -d '' p; do chown -h root:root "/${p#./}" 2>/dev/null; done
chown root:root / /etc /usr /usr/bin /usr/lib /usr/libexec /usr/share 2>/dev/null
chmod 755 / /etc /usr /usr/bin /usr/lib /usr/share
# Launchers that the image setup hides, so that an updated system matches a fresh one.
hide() {  # <launcher id>
	local src=/usr/share/applications/$1.desktop dst=/usr/local/share/applications/$1.desktop
	[ -f "$dst" ] && src=$dst   # keeps the name it was given when the system was built
	[ -f "$src" ] || return 0
	mkdir -p /usr/local/share/applications
	{ sed '/^NoDisplay=/d' "$src" | sed '0,/^\[Desktop Entry\]/s//[Desktop Entry]\nNoDisplay=true/'; } > "$dst.new" && mv "$dst.new" "$dst"
}
[ -f /usr/share/wacos/shell/app-terminal.qml ] && hide org.kde.konsole
[ -f /usr/share/wacos/shell/app-phone.qml ] && for a in app sms nonplasma; do hide org.kde.kdeconnect.$a; done
[ -f /usr/share/wacos/shell/app-web.qml ] && hide org.gnome.Epiphany
[ -f /usr/share/wacos/shell/app-photos.qml ] && hide org.kde.gwenview
[ -f /usr/share/wacos/shell/app-textedit.qml ] && hide org.kde.kwrite
# WacOS pointer in GTK programs as well
for f in /etc/gtk-3.0/settings.ini; do
	[ -f "$f" ] && ! grep -q '^gtk-cursor-theme-name' "$f" && sed -i '/^\[Settings\]/a gtk-cursor-theme-name = WacOS' "$f"
done
/usr/lib/x86_64-linux-gnu/glib-2.0/glib-compile-schemas /usr/share/glib-2.0/schemas >/dev/null 2>&1 || true
udevadm control --reload >/dev/null 2>&1 && udevadm trigger >/dev/null 2>&1 || true
# boot screen: make the WacOS theme the default and put it in the start-up image (installed systems only)
if [ -f /usr/share/plymouth/themes/wacos/wacos.plymouth ]; then
	update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth /usr/share/plymouth/themes/wacos/wacos.plymouth 200 >/dev/null
	update-alternatives --set default.plymouth /usr/share/plymouth/themes/wacos/wacos.plymouth >/dev/null
	grep -q ' / overlay' /proc/mounts || update-initramfs -u >/dev/null 2>&1 || echo "start-up image not rebuilt"
fi
# reload: the window manager re-reads its plugins, the desktop shell restarts by itself
pkill -KILL -x qs || true
echo "update $(cat /usr/share/wacos/update-level) applied. Sign out and in again (or restart) to load the new window frame."
