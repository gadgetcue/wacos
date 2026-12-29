# WacOS

A Mac-style desktop operating system, built on Ubuntu, that aims to run Linux, Windows, Android and macOS apps side by side.

**WacOS is an independent project. It is not affiliated with, endorsed by or sponsored by Apple Inc.** It contains no Apple software, artwork, fonts or sounds. See [Trademarks and affiliation](#trademarks-and-affiliation).

**Download:** [WacOS on the Releases page](https://github.com/gadgetcue/wacos/releases). Then follow the [installation guide](docs/install.md).

Status: early and experimental. It is tested mostly in emulators and virtual machines. On the one real laptop tried so far, version 0.6 stopped at a text screen when starting from USB; 0.7 contains a fix that has not been confirmed on real hardware yet. Do not install it on a machine whose data you care about.

![The WacOS desktop](docs/screenshots/desktop.jpg)

| Files | System Settings |
|---|---|
| ![Files](docs/screenshots/files.jpg) | ![System Settings](docs/screenshots/settings.jpg) |

| Control Centre | A Mac app (TextEdit from Darling), version 0.1 |
|---|---|
| ![Control Centre](docs/screenshots/control-centre.jpg) | ![TextEdit running through Darling](docs/screenshots/mac-textedit.jpg) |

## What works and what does not yet

| Apps | Layer | State |
|---|---|---|
| Linux | native packages, Flatpak | works |
| Windows | Wine | Notepad opens a window. No other app and no game has been tried. Games with kernel anti-cheat cannot work. |
| Android | Waydroid | **untested.** The set-up path is there and needs a one-time download of about 1 GB; no Android app has been started. |
| macOS, Intel apps | Darling | TextEdit and Chess (shipped with Darling) run, and installing from a .dmg works. Most real Mac apps still fail to start. |
| macOS, Apple-silicon apps | Darling with its experimental translator | **untested.** Our build starts such programs, but no app window has been shown. |
| Games, any platform | | **untested.** |

The desktop itself (menu bar, Dock, Launchpad, Spotlight-style search, Control Centre, notifications, widgets, Files, System Settings, the installer and the login screen) works in the emulator. `docs/research.md` explains what each app layer can really do.

## What was tested

Tests ran in QEMU without hardware acceleration and directly on the build machine. The list below was run in emulators. Real hardware is still largely untested (see the status note at the top).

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

It has: Start Page (Favourites, Frequently Visited, Privacy Report, Reading List, Recently Closed, backgrounds), three tab layouts (Separate, Compact, Vertical), pinned tabs, Tab Groups, tab overview, sidebar (tabs, bookmarks, Reading List, history), Favourites bar, Reader, dark mode for websites that have none, Hide Distracting Items, tracker blocking with a Privacy Report, HTTPS first, private windows, per-website settings, downloads, find on page, share, Export as PDF, web apps in the Dock, profiles, passwords and AutoFill, extensions, sync, page translation, Picture in Picture, and Settings.

Where these differ from Safari:

- **Passwords** are kept in the system keyring (`libsecret`, unlocked by your sign-in password), never in a file of Web's. There is no extra fingerprint or password prompt before one is shown. In the live session, which signs in by itself, the system asks you to create a keyring password the first time.
- **Extensions** are Chrome extensions (Manifest V3), not Safari's. They come from a Chrome Web Store address, a `.crx` or `.zip` file, or a folder. The engine supports only part of Chrome's extension interfaces, so some will not work fully.
- **Sync** is not iCloud. Bookmarks, the Reading List, Tab Groups and open tabs are kept in one file in a folder another service carries between your computers (Syncthing, Nextcloud, Dropbox) or on a WebDAV server. Passwords and history stay on the computer. The newest copy of each list wins.
- **Translation** is not done on the computer. The page's text is sent to Google Translate, or to a LibreTranslate server you name in Settings.

Checked on the build machine in a headless desktop (`tools/dev/websession.sh`): page loading, the three tab layouts, tab drag, pin, groups, overview, Reader, dark mode per site, hiding items, bookmarks, Reading List, history, downloads, find, permission prompt, script alert, certificate warning, private window (writes nothing to disk), session restore, cookies kept across a restart, light and dark appearance, saving, filling, showing and removing a password, contact AutoFill and strong password, a second profile, one extension (from a folder and a zip file; switched off, on and removed), deleting a profile, folder sync with a second computer played by editing the file, the WebDAV helper against a test server, translation from French, and Picture in Picture.

Not checked: inside the ISO or a virtual machine under KWin (glass blur, Dock icon, the keyring unlocking at sign-in, the Picture in Picture window), sound, camera and microphone, printing, real graphics hardware, and an extension downloaded from the Chrome Web Store (that host is closed to the build machine). Not built: the Apple Intelligence features.

## Layout

- `build/` scripts that build the root filesystem and the bootable ISO
- `rootfs-overlay/` files copied into the system image
- `shell/` the desktop shell (menu bar, Dock, Launchpad, Spotlight, Control Centre, Settings)
- `greeter/` the login screen
- `tools/decoration/` the window frame (native KWin plugin), `tools/windowd/` the window bridge
- `tools/notesdoc/` the Notes app's rich text helper (QML module WacOS.Notes; build with `build/notesdoc.sh` before `mkiso.sh` or an update package, needs qt6-declarative-dev in the tools folder)
- `tools/dev/headless/` quick test of one built-in app without the emulator

- `tools/dev/` test helpers (emulator, screenshots, running the image on the build machine)
- `tools/webengine/` the web engine helper for the Web app (`rootfs-overlay/usr/bin/wacos-{keyring,webext,websync}` are its other helpers)
- `tools/dev/` test helpers (emulator, screenshots, running the image on the build machine; `websession.sh` runs the Web app in a headless desktop)
- `docs/` research and design notes

## Build

Needs root on an Ubuntu or Debian machine, about 30 GB of free disk and a network connection. `sudo build/build.sh` runs the four steps:

1. `build/bootstrap.sh` makes the base system (Ubuntu 26.10 minimal) and installs `build/packages.list`
2. `build/darling.sh` adds the Mac app layer. It needs the two Darling nightly packages (`darling-*-host-x86_64.tar.xz` and `darling-*-macho.tar.xz`, from https://downloads.darlinghq.org/#/nightly/) in the folder named by `DARLING_DIR`
3. `build/configure.sh` copies the WacOS files in and builds our own programs
4. `build/mkiso.sh` writes the bootable ISO (live system and installer)

## Test

There is no hardware virtualisation on the build machine, so tests run two ways:

- `tools/dev/vmiso.sh` boots the ISO in QEMU (slow, full system; needs QEMU 9 or newer, older ones crash the software renderer)
- `tools/dev/inroot.sh` and `tools/dev/native.sh` run the image's programs directly on the build machine (fast; used for Mac, Windows and shell checks)

The live session signs in as user `wacos` with password `wacos`. The installer asks for your own account.

## Getting a disk image

Download it from the [Releases page](https://github.com/gadgetcue/wacos/releases) and follow the [installation guide](docs/install.md), or build it with the steps above.

## Credits and support

WacOS is made by **GadgetCue**. Its look, motion and many features follow [MacDock](https://github.com/gadgetcue/MacDock), by the same author. It stands on Ubuntu, KDE's KWin, Quickshell, Qt, Darling, Wine, Waydroid and the other projects listed in [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

If you like it, please follow to show your support:

- YouTube: [@gadgetcue](https://www.youtube.com/@gadgetcue)
- Instagram: [@gadgetcue](https://www.instagram.com/gadgetcue)

## Licence

WacOS is free software under the **GNU General Public License, version 3 or (at your option) any later version**. See [LICENSE](LICENSE).

Some parts come from other projects and keep their own notices: the glass effect in `tools/glass` is a fork of KWin's blur effect (GPL-2.0-or-later), and `patches/darling` are changes to Darling (GPL-3.0-or-later). The full list, including what a built disk image contains, is in [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

## Trademarks and affiliation

WacOS is not affiliated with, endorsed by or sponsored by Apple Inc., Microsoft, Google, Canonical, KDE or the Darling project.

Apple, Mac, macOS, Finder, Safari, Launchpad, Spotlight, TextEdit, Xcode and Final Cut Pro are trademarks of Apple Inc. Windows is a trademark of Microsoft Corporation. Android is a trademark of Google LLC. Ubuntu is a trademark of Canonical Ltd. These names are used here only to say what WacOS is compatible with or modelled on.

WacOS ships no Apple code, libraries, icons, wallpapers, fonts or sounds. The interface follows macOS conventions with original artwork and the Inter typeface. Mac apps are run by Darling, an open-source reimplementation; no part of macOS is included or needed. You are responsible for holding a licence for any app you run, and some Mac apps are licensed only for Apple-branded computers.

## Contributing

Issues and pull requests are welcome. By contributing you agree that your contribution is licensed under GPL-3.0-or-later. Do not submit anything copied from Apple software or made by disassembling it; work from public documentation only.
