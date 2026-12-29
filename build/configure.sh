#!/bin/bash
# Apply the WacOS overlay and system settings to the root filesystem.
. "$(dirname "$0")/lib.sh"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
mount_chroot
rsync -a "$HERE/rootfs-overlay/" "$ROOT/"
mkdir -p "$ROOT/usr/share/wacos"
rsync -a --delete "$HERE/shell/" "$ROOT/usr/share/wacos/shell/"
rsync -a --delete "$HERE/greeter/" "$ROOT/usr/share/wacos/greeter/"
mkdir -p "$ROOT/var/lib/greetd" && in_chroot chown _greetd:_greetd /var/lib/greetd 2>/dev/null || true
chmod 440 "$ROOT/etc/sudoers.d/90-wacos-live"
# Our own helper programs.
( cd "$HERE/tools/windowd" && cargo build --release --quiet )
install -Dm755 "$HERE/tools/windowd/target/release/wacos-windowd" "$ROOT/usr/libexec/wacos-windowd"
bash "$HERE/build/decoration.sh"
bash "$HERE/build/glass.sh"
bash "$HERE/build/web.sh"
bash "$HERE/build/genie.sh"

echo wacos > "$ROOT/etc/hostname"
printf '127.0.0.1 localhost\n127.0.1.1 wacos\n' > "$ROOT/etc/hosts"
cat > "$ROOT/etc/os-release" <<EOF
NAME="WacOS"
PRETTY_NAME="WacOS ${VERSION:-0.5}"
ID=wacos
ID_LIKE="ubuntu debian"
VERSION_ID="${VERSION:-0.5}"
VERSION="${VERSION:-0.5} (based on Ubuntu 26.10)"
UBUNTU_CODENAME=stonking
VERSION_CODENAME=stonking
HOME_URL="https://github.com/gadgetcue/wacos"
EOF
# The installer names the version being installed.
sed -i -E "s/^(  (shortVersion|version)): .*/\1: \"${VERSION:-0.5}\"/; s/^(  (shortVersionedName|versionedName)): .*/\1: WacOS ${VERSION:-0.5}/" "$ROOT/etc/calamares/branding/wacos/branding.desc"
in_chroot locale-gen en_US.UTF-8 >/dev/null
echo 'LANG=en_US.UTF-8' > "$ROOT/etc/default/locale"
in_chroot id wacos >/dev/null 2>&1 || in_chroot useradd -m -s /bin/bash wacos
in_chroot usermod -aG sudo,video,audio,render,input,plugdev wacos 2>/dev/null || true
in_chroot usermod -c "WacOS" wacos
echo 'wacos:wacos' | in_chroot chpasswd
in_chroot systemctl enable greetd NetworkManager systemd-resolved systemd-timesyncd bluetooth >/dev/null 2>&1 || true
in_chroot systemctl set-default graphical.target >/dev/null
# Plain names for the built-in apps. The copies in /usr/local/share win over the packaged
# launchers, so package updates do not bring the old names back.
mkdir -p "$ROOT/usr/local/share/applications"
rename_app() {  # <launcher id> <name> [hide]
	local src="$ROOT/usr/share/applications/$1.desktop" dst="$ROOT/usr/local/share/applications/$1.desktop"
	[ -f "$src" ] || return 0
	python3 - "$src" "$dst" "$2" "${3:-}" <<'PY'
import re, sys
src, dst, name, hide = sys.argv[1:5]
out, main = [], False
for line in open(src, encoding="utf-8").read().splitlines():
    if line.startswith("["):
        main = line.strip() == "[Desktop Entry]"
        out.append(line)
        if main:
            out.append("Name=" + name)
            if hide:
                out.append("NoDisplay=true")
        continue
    # Only the main group changes; the actions of an app keep their own names.
    if main and re.match(r"(Name|GenericName|Comment|NoDisplay)(\[[^]]*\])?=", line):
        continue
    out.append(line)
open(dst, "w", encoding="utf-8").write("\n".join(out) + "\n")
PY
}
rename_app org.kde.dolphin "Dolphin" hide   # our own Files app (shell/app-files.qml) replaces it
rename_app org.kde.gwenview "Photos" hide   # our own Photos (shell/app-photos.qml) is the one shown
rename_app org.kde.ark "Archive Utility"
rename_app org.kde.kate "Code Editor"
rename_app org.kde.kwrite "Text Editor" hide   # our own TextEdit (shell/app-textedit.qml) replaces it
rename_app org.kde.konsole "Konsole" hide   # Terminal is our own app (shell/app-terminal.qml)
rename_app org.gnome.Epiphany "Epiphany" hide
rename_app winetricks "Windows App Tools"
rename_app Waydroid "Android"
rename_app calamares "Install WacOS" hide
# KDE Connect only works for the Phone app (shell/app-phone.qml), so its own launchers stay out of sight.
for app in app sms nonplasma; do rename_app org.kde.kdeconnect.$app "KDE Connect" hide; done
# WacOS pointer in GTK programs as well
for f in "$ROOT"/etc/gtk-3.0/settings.ini; do
	[ -f "$f" ] && ! grep -q '^gtk-cursor-theme-name' "$f" && sed -i '/^\[Settings\]/a gtk-cursor-theme-name = WacOS' "$f"
done
in_chroot /usr/lib/x86_64-linux-gnu/glib-2.0/glib-compile-schemas /usr/share/glib-2.0/schemas >/dev/null 2>&1 || true
# Services nobody needs on a desktop image.
in_chroot systemctl mask apt-daily.timer apt-daily-upgrade.timer motd-news.timer e2scrub_all.timer >/dev/null 2>&1 || true
in_chroot systemctl disable waydroid-container.service >/dev/null 2>&1 || true
rm -f "$ROOT/usr/sbin/policy-rc.d.disabled"
echo configured
