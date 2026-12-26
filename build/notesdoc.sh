#!/bin/bash
# Build the Notes app's rich text helper (tools/notesdoc, QML module WacOS.Notes) and put it in the
# root filesystem. Like the window frame, it is compiled in the tools folder (an Ubuntu folder of the
# image's release) so that it links against the image's Qt:
#   apt-get install qt6-base-dev qt6-declarative-dev g++ cmake ninja-build
. "$(dirname "$0")/lib.sh"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
TOOLROOT="${TOOLROOT:-/home/user/build/qemuroot}"
OUT=/home/user/build/notesdoc-build
[ -x "$TOOLROOT/usr/bin/cmake" ] || { echo "tools folder $TOOLROOT has no cmake" >&2; exit 1; }
mountpoint -q "$TOOLROOT/home/user" || { mkdir -p "$TOOLROOT/home/user"; mount --rbind /home/user "$TOOLROOT/home/user"; }
chroot "$TOOLROOT" /usr/bin/env -i PATH=/usr/bin:/bin HOME=/root bash -c \
	"cmake -G Ninja -S '$HERE/tools/notesdoc' -B '$OUT' -DCMAKE_BUILD_TYPE=Release >/dev/null && { ninja -C '$OUT' >/tmp/notesdoc.log 2>&1 || { cat /tmp/notesdoc.log; exit 1; }; }"
DEST="$ROOT/usr/lib/x86_64-linux-gnu/qt6/qml/WacOS/Notes"
install -Dm755 "$OUT/WacOS/Notes/libwacosnotes.so" "$DEST/libwacosnotes.so"
install -Dm644 "$OUT/WacOS/Notes/qmldir" "$DEST/qmldir"
install -Dm644 "$OUT/WacOS/Notes/wacosnotes.qmltypes" "$DEST/wacosnotes.qmltypes"
echo "notes helper built"
