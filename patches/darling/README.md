# Changes to the Darling source tree

Apply on top of the commit named in `/opt/darling/VERSION` before running `build/darling-build.sh`:

    git -C "$DARLING_SRC" apply /path/to/wacos/patches/darling/*.patch

- `0001-arm64-tiff-handlers-and-fault-trace.patch`: ARM64 programs may call the TIFF handler
  setters (they do nothing, as on the 32-bit path), and `DARLING_ARM64_FAULT_TRACE=1` prints the
  signal and call trail when an ARM64 program is about to be ended by a fault.

- `0002-coremedia-buffer-queue-and-sample-functions.patch` (made against Darling `8efce0aa`, 26 Dec 2026):
  our own CoreMedia code in place of placeholders. `CMBufferQueue` (the queue of timed buffers that
  video players and editors feed decoders from: ordering, totals, end of data, triggers, validation)
  and 20 `CMSampleBuffer` functions (per-sample timing and sizes, copies, sub-ranges, data buffer,
  readiness, failure and invalidation). Written from Apple's public documentation only. Tests:
  `tests/src/coremedia_bufferqueue.c` and `tests/src/coremedia_samplebuffer_samples.c`. They compile and
  link; they have not been run yet, neither in WacOS nor on a Mac. Not done: the audio buffer-list
  functions, trim and speed attachments in output timing, and the data-failed notification.

Two files the tree expects from a server we cannot reach are supplied by hand: the Swift runtime
libraries (copied from the nightly package into `src/external/swift`) and
`src/external/icu/darling/data/icudt78l.dat.xz` (made with `xz` from the nightly's `icudt78l.dat`).
