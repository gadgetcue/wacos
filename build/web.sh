#!/bin/bash
# Build the web engine helper of the Web app (tools/webengine) and put it in the root filesystem.
# Like the window frame, it is compiled in the tools folder, an Ubuntu folder of the same release
# as the image, so that it links against the same Qt:
#   apt-get install qt6-webengine-dev qt6-base-dev qt6-declarative-dev g++ cmake ninja-build
. "$(dirname "$0")/lib.sh"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
TOOLROOT="${TOOLROOT:-/home/user/build/qemuroot}"
OUT=/home/user/build/web-build
[ -e "$TOOLROOT/usr/include/x86_64-linux-gnu/qt6/QtWebEngineQuick" ] || { echo "tools folder $TOOLROOT has no qt6-webengine-dev" >&2; exit 1; }
mountpoint -q "$TOOLROOT/home/user" || { mkdir -p "$TOOLROOT/home/user"; mount --rbind /home/user "$TOOLROOT/home/user"; }
chroot "$TOOLROOT" /usr/bin/env -i PATH=/usr/bin:/bin HOME=/root bash -c \
	"cmake -G Ninja -S '$HERE/tools/webengine' -B '$OUT' -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr >/dev/null && ninja -C '$OUT' >/dev/null"
install -Dm755 "$OUT/libwacosweb.so" "$ROOT/usr/lib/wacos/libwacosweb.so"
echo "web engine helper built"
