# Research, 25 December 2026

Everything here was checked on 25 December 2026. It replaces the November notes where they differ.

## macOS apps

- **Darling** (GPL-3, github.com/darlinghq/darling) is the only open layer. It is much further along than in November. The 3 December 2026 progress post shows Steam for Mac, VLC, Cuphead, Age of Empires II, DEVONthink, Redline and CarbonSketch running, with a Metal shader compiler (MSLC), Metal on OpenGL and Vulkan, SwiftUI through OpenSwiftUI, WebKit with WebGL, its own Finder (mounts DMGs) and System Preferences. Source: https://blog.darlinghq.org/2026/12/03/steam-webkit-and-the-road-to-mac-os-9/
- Limits: x86-64 Mac binaries only on a PC (arm64-only apps fail; universal apps run through their Intel slice). Performance is weak because Mach calls go through a userspace server. Xcode and Notes only start when Apple's own libraries are supplied, which we cannot ship. No iCloud, App Store or Sign in with Apple.
- Nightly builds are published daily and kept 7 days: https://downloads.darlinghq.org/#/nightly/ . They install to /opt/darling and name Ubuntu 26.04 as the reference host. They need glibc 2.36+, FFmpeg 8, libjpeg 8, FUSE 2, Mesa, Vulkan loader.
- **Reef** (Cutefish) runs about 12 tested Mac apps (CotEditor, NetNewsWire, Ghostty, Keka, IINA) but is proprietary with no published source, so it cannot be bundled. Source: https://linuxiac.com/cutefish-linux-makes-running-macos-apps-a-reality/
- **A macOS virtual machine** runs everything, but Apple's licence allows macOS only on Apple hardware, and macOS 26 is the last Intel release. Not shipped.

## Windows apps

- Wine 11.0 (January 2026): NTSYNC kernel driver support, new WoW64 mode, Wayland driver improvements. Development line is 11.21. Ubuntu 26.10 ships Wine 10.0; WineHQ publishes newer builds.
- Proton (through Steam or umu-launcher) for games, with DXVK and VKD3D. Games with kernel anti-cheat do not run.

## Android apps

- Waydroid 1.6.3, packaged in Ubuntu 26.10. Runs LineageOS in a container, needs the binder kernel module (in Ubuntu's kernel) and Wayland. GPU acceleration on Intel and AMD; NVIDIA falls back to software rendering. Multi-window mode puts each app in its own window.

## Desktop

- KWin 6.7 as the compositor, without the Plasma desktop: blur, magic-lamp minimise, overview, trackpad gestures, fractional scaling, HDR and VRR.
- Shell written with Quickshell 0.3 (QML, packaged in Ubuntu 26.10), which supports layer-shell and background blur.
- Global menus work for Qt and GTK3 apps that export them. Electron, Firefox and GTK4 apps do not export menus, so the menu bar shows a standard fallback menu for those.

## Base system

- Ubuntu 26.10 (kernel 7.3, Mesa 26.2, Qt 6.11), built from a minimal bootstrap with no snap and no full desktop environment. Chosen over Arch because Darling's builds target Ubuntu and every other layer is packaged there.
- Ubuntu 26.10 is supported until July 2027; the plan is to move to 28.04 LTS when it ships.

## Reference: FlowOS

Arch, KDE Plasma, Wine and Proton, Waydroid, Darling preview (two simple apps listed), closed source, paid. Source: https://webiano.digital/flowos-promises-windows-macos-linux-and-android-apps-for-20/

## Legal limits

- No Apple artwork, wallpapers, icons or the San Francisco font. The interface follows macOS conventions with original assets and the Inter font.
- No macOS, no Apple libraries.
