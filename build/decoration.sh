#!/bin/bash
# Build the native window frame (tools/decoration) and put it in the root filesystem.
# It is compiled in the tools folder, an Ubuntu folder of the same release as the image
# (the one tools/dev/qemu.sh uses), so that it links against the same KWin as the image has:
#   apt-get install libkdecorations3-dev qt6-base-dev extra-cmake-modules libkf6coreaddons-dev g++ cmake ninja-build
. "$(dirname "$0")/lib.sh"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
TOOLROOT="${TOOLROOT:-/home/user/build/qemuroot}"
OUT=/home/user/build/deco-build
[ -x "$TOOLROOT/usr/bin/cmake" ] || { echo "tools folder $TOOLROOT has no cmake" >&2; exit 1; }
# The tools folder sees /home/user at the same path (tools/dev/qemu.sh binds it).
mountpoint -q "$TOOLROOT/home/user" || { mkdir -p "$TOOLROOT/home/user"; mount --rbind /home/user "$TOOLROOT/home/user"; }
chroot "$TOOLROOT" /usr/bin/env -i PATH=/usr/bin:/bin HOME=/root bash -c \
	"cmake -G Ninja -S '$HERE/tools/decoration' -B '$OUT' -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr >/dev/null && ninja -C '$OUT' >/dev/null"
install -Dm755 "$OUT/org.wacos.decoration.so" "$ROOT/usr/lib/x86_64-linux-gnu/qt6/plugins/org.kde.kdecoration3/org.wacos.decoration.so"
echo "window frame built"
