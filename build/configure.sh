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

echo wacos > "$ROOT/etc/hostname"
printf '127.0.0.1 localhost\n127.0.1.1 wacos\n' > "$ROOT/etc/hosts"
cat > "$ROOT/etc/os-release" <<EOF
NAME="WacOS"
PRETTY_NAME="WacOS 0.1"
ID=wacos
ID_LIKE="ubuntu debian"
VERSION_ID="0.1"
VERSION="0.1 (based on Ubuntu 26.10)"
UBUNTU_CODENAME=stonking
VERSION_CODENAME=stonking
HOME_URL="https://github.com/gadgetcue/wacos"
EOF
in_chroot locale-gen en_US.UTF-8 >/dev/null
echo 'LANG=en_US.UTF-8' > "$ROOT/etc/default/locale"
in_chroot id wacos >/dev/null 2>&1 || in_chroot useradd -m -s /bin/bash wacos
in_chroot usermod -aG sudo,video,audio,render,input,plugdev wacos 2>/dev/null || true
in_chroot usermod -c "WacOS" wacos
echo 'wacos:wacos' | in_chroot chpasswd
in_chroot systemctl enable greetd NetworkManager systemd-resolved systemd-timesyncd bluetooth >/dev/null 2>&1 || true
in_chroot systemctl set-default graphical.target >/dev/null
# Services nobody needs on a desktop image.
in_chroot systemctl mask apt-daily.timer apt-daily-upgrade.timer motd-news.timer e2scrub_all.timer >/dev/null 2>&1 || true
in_chroot systemctl disable waydroid-container.service >/dev/null 2>&1 || true
rm -f "$ROOT/usr/sbin/policy-rc.d.disabled"
echo configured
