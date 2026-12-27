# Changes to the Darling source tree

Apply on top of the commit named in `/opt/darling/VERSION` before running `build/darling-build.sh`:

    git -C "$DARLING_SRC" apply /path/to/wacos/patches/darling/*.patch

- `0001-arm64-tiff-handlers-and-fault-trace.patch`: ARM64 programs may call the TIFF handler
  setters (they do nothing, as on the 32-bit path), and `DARLING_ARM64_FAULT_TRACE=1` prints the
  signal and call trail when an ARM64 program is about to be ended by a fault.

- `0002-coremedia-buffer-queue-and-sample-functions.patch` (made against Darling `8efce0aa`, 26 Dec 2026):
  our own CoreMedia code in place of placeholders, written from Apple's public documentation and the
  public H.264, H.265 and ISO 14496-15 standards only.
  - `CMBufferQueue`: the queue of timed buffers that video players and editors feed decoders from
    (ordering, totals, end of data, triggers, validation).
  - 20 `CMSampleBuffer` functions: per-sample timing and sizes, copies, sub-ranges, data buffer,
    readiness, failure and invalidation.
  - Video formats from H.264 and HEVC parameter sets (`CMVideoFormatDescriptionCreateFromH264ParameterSets`,
    `...FromHEVCParameterSets`, `...GetHEVCParameterSetAtIndex`): reads the picture size from the
    sequence parameter set and stores the sets as an avcC or hvcC record, where VideoToolbox looks.
  - 7 audio functions: sample buffers from packet descriptions, the data as an `AudioBufferList`,
    copying PCM frames, a data buffer from an `AudioBufferList`, packet descriptions.

  Tests: `tests/src/coremedia_bufferqueue.c`, `coremedia_samplebuffer_samples.c`,
  `coremedia_parameter_sets.c`, `coremedia_samplebuffer_audio.c`. They compile and link (x86_64); they
  have not been run yet, neither in WacOS nor on a Mac. Not done: trim and speed attachments in output
  timing, the data-failed notification, colour and aspect extensions from the parameter sets' VUI.

Two files the tree expects from a server we cannot reach are supplied by hand: the Swift runtime
libraries (copied from the nightly package into `src/external/swift`) and
`src/external/icu/darling/data/icudt78l.dat.xz` (made with `xz` from the nightly's `icudt78l.dat`).

## 0003: SwiftUI and overlay names a Mac video editor binds

For Darling 8efce0aa (submodules OpenSwiftUI and swift). Adds the names that the free editor Editroom
binds and that were still missing when SwiftUI is built from OpenSwiftUI (Swift 6.3 toolchain): Window and
Settings scenes, openSettings, app storage for text, hover, a simple Menu, canvas text, a few async
AVFoundation keys, two CoreMedia getters and item-provider loading. The first window now takes the
`defaultSize` the app asks for.

Several are stand-ins, and each says so in the source: scrollTo does not scroll, custom menu-bar menus
are not added, Menu opens its items in place, lazy stacks are not lazy, and a few styling modifiers do
nothing. It builds, and a name comparison shows nothing Editroom requires is missing. It has not been run.

