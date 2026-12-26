#!/bin/bash
# Build the genie effect (tools/genie) and put it in the root filesystem.
# Compiled in the tools folder so that it links against the same KWin as the image has:
#   apt-get install kwin-dev libepoxy-dev libdrm-dev libkf6config-dev libkf6i18n-dev extra-cmake-modules g++ cmake ninja-build
. "$(dirname "$0")/lib.sh"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
TOOLROOT="${TOOLROOT:-/home/user/build/qemuroot}"
OUT=/home/user/build/genie-build
[ -x "$TOOLROOT/usr/bin/cmake" ] || { echo "tools folder $TOOLROOT has no cmake" >&2; exit 1; }
mountpoint -q "$TOOLROOT/home/user" || { mkdir -p "$TOOLROOT/home/user"; mount --rbind /home/user "$TOOLROOT/home/user"; }
chroot "$TOOLROOT" /usr/bin/env -i PATH=/usr/bin:/bin HOME=/root bash -c \
	"cmake -G Ninja -S '$HERE/tools/genie' -B '$OUT' -DCMAKE_BUILD_TYPE=Release >/dev/null && ninja -C '$OUT' 2>&1 | tail -25"
install -Dm755 "$OUT/wacosgenie.so" "$ROOT/usr/lib/x86_64-linux-gnu/qt6/plugins/kwin/effects/plugins/wacosgenie.so"
echo "genie effect built"
