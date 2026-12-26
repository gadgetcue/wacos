#!/bin/bash
# Build our own copy of the Mac app layer from the Darling source tree, with the translator
# for Apple-silicon (arm64) apps switched on. Takes many hours on a small machine and about
# 25 GB of disk; run it again to continue after a stop.
#   DARLING_SRC    the source tree (git clone --recursive of darlinghq/darling)
#   DARLING_BUILD  the build folder
# It compiles inside the tools folder (same Ubuntu release as the image), which needs the
# packages in debian/control of the source tree plus libboost-dev libfmt-dev git-lfs xz-utils.
set -euo pipefail
DARLING_SRC="${DARLING_SRC:-/home/user/src/darling}"
DARLING_BUILD="${DARLING_BUILD:-/home/user/build/darling-build}"
TOOLROOT="${TOOLROOT:-/home/user/build/qemuroot}"
JOBS="${JOBS:-$(nproc)}"
mkdir -p "$DARLING_BUILD"
mountpoint -q "$TOOLROOT/home/user" || { mkdir -p "$TOOLROOT/home/user"; mount --rbind /home/user "$TOOLROOT/home/user"; }
run() { chroot "$TOOLROOT" /usr/bin/env -i PATH=/usr/bin:/bin HOME=/root "$@"; }
[ -f "$DARLING_BUILD/build.ninja" ] || run cmake -G Ninja -S "$DARLING_SRC" -B "$DARLING_BUILD" \
	-DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/opt/darling \
	-DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++ \
	-DWITH_DYNARMIC=ON -DDYNARMIC_USE_BUNDLED_EXTERNALS=ON "-DDARLING_ARCHS=x86_64;arm64"
run nice -n 10 ninja -C "$DARLING_BUILD" -j "$JOBS"
echo "$DARLING_SRC" > "$DARLING_BUILD/.wacos-source"
touch "$DARLING_BUILD/.wacos-built"
echo "Mac app layer built in $DARLING_BUILD"
