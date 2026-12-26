# WacOS

A Mac-style desktop operating system that runs Linux, Windows, Android and macOS apps.

Status: early build. See `docs/research.md` for what each app layer can really run.

| Apps | Layer | State in version 0.1 |
|---|---|---|
| Linux | native packages, Flatpak | works |
| Windows | Wine 10 | Notepad opens a window; other apps not tried yet; no kernel anti-cheat games |
| Android | Waydroid | set-up path is there; needs a one-time 1 GB download |
| macOS (Intel apps) | Darling | TextEdit and Chess run; .dmg install works; many real apps still fail to start |
| macOS (Apple-silicon apps) | Darling with the Dynarmic translator | our own build, see `build/darling-build.sh` |

## What was tested

Tests ran in QEMU without hardware acceleration and directly on the build machine. Nothing has been run on a real computer yet.

Passed:

- Live ISO boots to the desktop; the disc self-check passes; no crashes
- Installer: every page, erase a disk, copy the system, create the user; the installed disk boots to the login screen and signing in reaches the desktop
- Desktop: menu bar and its menus, Dock with magnification, Launchpad, Spotlight, Control Centre, notifications, widgets, the top pill, all 16 Settings pages, dark mode in apps, window frame
- Wi-Fi (virtual adapter): list networks, join with a password, address received
- Bluetooth (virtual adapter): adapter and nearby device listed
- Mac apps: install window for an .app, real .dmg unpack and install with icon and launcher, TextEdit typing, Chess window
- Windows apps: Notepad window
- Mac, Windows and Linux windows side by side

Not tested, or known not to work:

- Real hardware of any kind: graphics cards, real Wi-Fi and Bluetooth chips, sound, sleep, battery, touchpads
- UEFI installs (the test machine is BIOS), disk encryption, dual boot
- Speed and memory on real hardware (the emulator is far too slow to judge smoothness)
- Chess draws its 3D board only partly; Mac windows can open partly off screen
- The lock screen is a cover, not a secure lock

## Web browser

The Web app (`wacos-app web`, `shell/app-web.qml`) is our own Safari-style browser. It draws pages with Qt WebEngine inside the same window parts the other built-in apps use, so it has the same glass and buttons. `build/web.sh` builds a small helper (`tools/webengine`, installed as `/usr/lib/wacos/libwacosweb.so`) that starts the web engine inside Quickshell and blocks trackers.

It has: Start Page (Favourites, Frequently Visited, Privacy Report, Reading List, Recently Closed, backgrounds), three tab layouts (Separate, Compact, Vertical), pinned tabs, Tab Groups, tab overview, sidebar (tabs, bookmarks, Reading List, history), Favourites bar, Reader, dark mode for websites that have none, Hide Distracting Items, tracker blocking with a Privacy Report, HTTPS first, private windows, per-website settings, downloads, find on page, share, Export as PDF, web apps in the Dock, and Settings.

Checked on the build machine in a headless desktop (`tools/dev/websession.sh`), not yet inside an ISO: page loading, the three tab layouts, tab drag, pin, groups, overview, Reader, dark mode per site, hiding items, bookmarks, Reading List, history, downloads, find, permission prompt, script alert, certificate warning, private window, session restore, light and dark appearance.

Not checked: inside the ISO under KWin (glass blur, Dock icon, opening links from other apps), sound and video, camera and microphone, printing, real graphics hardware. Not built: profiles, passwords and AutoFill, extensions, sync, the Apple Intelligence features, built-in translation, Picture in Picture.

## Layout

- `build/` scripts that build the root filesystem and the bootable ISO
- `rootfs-overlay/` files copied into the system image
- `shell/` the desktop shell (menu bar, Dock, Launchpad, Spotlight, Control Centre, Settings)
- `greeter/` the login screen
- `tools/decoration/` the window frame (native KWin plugin), `tools/windowd/` the window bridge
- `tools/webengine/` the web engine helper for the Web app
- `tools/dev/` test helpers (emulator, screenshots, running the image on the build machine; `websession.sh` runs the Web app in a headless desktop)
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
