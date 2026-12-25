# WacOS

A Mac-style desktop operating system that runs Linux, Windows, Android and macOS apps.

Status: early build. See `docs/research.md` for what each app layer can really run, and `docs/architecture.md` for how the system is put together.

| Apps | Layer | State |
|---|---|---|
| Linux | native, plus Flatpak and .deb | works |
| Windows | Wine and Proton | most apps and games; no kernel anti-cheat games |
| Android | Waydroid | works; needs an Intel or AMD GPU for speed |
| macOS | Darling (nightly) | experimental; Intel Mac apps only, many apps do not run |

## Layout

- `build/` scripts that build the root filesystem and the bootable ISO
- `rootfs-overlay/` files copied into the system image
- `shell/` the desktop shell (menu bar, Dock, Launchpad, Spotlight, Control Centre)
- `tools/` helpers (app opener, window bridge)
- `docs/` research and design notes

## Build

Needs an Ubuntu or Debian host with root. `sudo build/build.sh` produces `out/wacos.iso`.
