# WacOS

A Mac-style desktop operating system that runs Linux, Windows, Android and macOS apps.

Status: early build. See `docs/research.md` for what each app layer can really run.

| Apps | Layer | State |
|---|---|---|
| Linux | native, plus Flatpak and .deb | works |
| Windows | Wine and Proton | most apps and games; no kernel anti-cheat games |
| Android | Waydroid | works; needs an Intel or AMD GPU for speed |
| macOS | Darling (nightly) | experimental; Intel Mac apps only, many apps do not run |

## Layout

- `build/` scripts that build the root filesystem and the bootable ISO
- `rootfs-overlay/` files copied into the system image
- `shell/` the desktop shell (menu bar, Dock, Launchpad, Spotlight, Control Centre, Settings)
- `greeter/` the login screen
- `tools/decoration/` the window frame (native KWin plugin), `tools/windowd/` the window bridge
- `tools/dev/` test helpers (emulator, screenshots, running the image on the build machine)
- `docs/` research and design notes

## Build

Needs root on an Ubuntu or Debian machine. `sudo build/build.sh` runs the four steps:

1. `build/bootstrap.sh` makes the base system (Ubuntu 26.10 minimal) and installs `build/packages.list`
2. `build/darling.sh` adds the Mac app layer
3. `build/configure.sh` copies the WacOS files in and builds our own programs
4. `build/mkiso.sh` writes the bootable ISO (live system and installer)

## Test

There is no hardware virtualisation on the build machine, so tests run two ways:

- `tools/dev/vmiso.sh` boots the ISO in QEMU (slow, full system; needs QEMU 9 or newer, older ones crash the software renderer)
- `tools/dev/inroot.sh` and `tools/dev/native.sh` run the image's programs directly on the build machine (fast; used for Mac, Windows and shell checks)
