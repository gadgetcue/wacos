# Changes to the Darling source tree

Apply on top of the commit named in `/opt/darling/VERSION` before running `build/darling-build.sh`:

    git -C "$DARLING_SRC" apply /path/to/wacos/patches/darling/*.patch

- `0001-arm64-tiff-handlers-and-fault-trace.patch`: ARM64 programs may call the TIFF handler
  setters (they do nothing, as on the 32-bit path), and `DARLING_ARM64_FAULT_TRACE=1` prints the
  signal and call trail when an ARM64 program is about to be ended by a fault.

Two files the tree expects from a server we cannot reach are supplied by hand: the Swift runtime
libraries (copied from the nightly package into `src/external/swift`) and
`src/external/icu/darling/data/icudt78l.dat.xz` (made with `xz` from the nightly's `icudt78l.dat`).
