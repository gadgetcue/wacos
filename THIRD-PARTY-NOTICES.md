# Third-party notices

WacOS as a whole is licensed under the GNU General Public License, version 3 or later (see `LICENSE`). This file lists the parts that come from, or are modelled on, other projects.

## Code in this repository

| Path | From | Licence | Notes |
|---|---|---|---|
| `tools/glass/` (`blur.cpp`, `blur.h`, `main.cpp`, the shaders other than `lens.*`) | KWin's blur effect, https://invent.kde.org/plasma/kwin | GPL-2.0-or-later | Copyright 2010 Fredrik Höglund, 2011 Philipp Knechtges, 2018 Alex Nemeth, and the KWin authors. Changed by WacOS: renamed to the `wacosglass` effect and given a lens pass. The original notices are kept in each file. Text in `LICENSES/GPL-2.0-or-later.txt`; used here under the "or later" option as GPL-3.0-or-later. |
| `patches/darling/` | Changes to Darling, https://github.com/darlinghq/darling | GPL-3.0-or-later | Copyright the Darling developers and the WacOS contributors. The patches follow Darling's rule of working from public documentation only. Apple's programming-interface names appear in them because that is what Mac apps call; no Apple source code is included. |
| `tools/dev/webinput/wlr-virtual-pointer-unstable-v1.xml` (where present) | wlroots protocols, https://gitlab.freedesktop.org/wlroots/wlr-protocols | MIT-style, notice kept in the file | Copyright 2019 Josef Gajdusek. Test helper only, not part of the system image. |
| `shell/GlassRim.qml`, `tools/glass/shaders/lens.*`, and layout and timing values across `shell/` and `web/` | MacDock, https://github.com/gadgetcue/MacDock | MIT (text in `LICENSES/MIT.txt`) | MacDock is by the same author as WacOS. The parts ported from it are offered here under GPL-3.0-or-later. |
| `tools/windowd/` Rust dependencies (`Cargo.lock`) | crates.io: wayland-client, wayland-protocols-plasma and their dependencies | MIT, or MIT / Apache-2.0 | Downloaded at build time, not stored here. |

Everything else in the repository (the shell, built-in apps, login screen, build scripts, web preview, mockups, wallpaper, boot screen, logo and app icons) is original to WacOS.

## Typeface

The interface uses Inter (SIL Open Font License 1.1, https://rsms.me/inter/), installed from Ubuntu's `fonts-inter` package. The web preview and mockups load it from Google Fonts. No font files are stored in this repository.

## What a built disk image contains

The ISO is assembled at build time from other projects' packages. None of them is stored in this repository. Anyone who gives the ISO to others must also meet these licences, which for the copyleft ones means offering the matching source code.

| Component | Licence | Source |
|---|---|---|
| Ubuntu 26.10 base system and Linux kernel | many; mostly GPL, LGPL, MIT, BSD (see `/usr/share/doc/*/copyright` in the image) | https://ubuntu.com |
| KWin, KDecoration, Breeze, Dolphin, Konsole and other KDE software | GPL-2.0-or-later, LGPL-2.1-or-later | https://kde.org |
| Qt 6, Qt WebEngine | LGPL-3.0 / GPL-3.0 | https://www.qt.io |
| Quickshell | LGPL-3.0 | https://quickshell.org |
| Darling (Mac app layer), with the open-source Darwin components, Swift runtime and ICU it carries | GPL-3.0-or-later; parts under APSL 2.0, Apache-2.0, BSD, Unicode licence | https://www.darlinghq.org |
| Wine | LGPL-2.1-or-later | https://www.winehq.org |
| NVIDIA graphics driver (the unmodified Ubuntu packages, installed at start only on NVIDIA machines) | NVIDIA driver licence (proprietary); its kernel modules are MIT / GPL-2.0 | https://www.nvidia.com |
| Waydroid | GPL-3.0 | https://waydro.id |
| Calamares installer | GPL-3.0-or-later | https://calamares.io |
| Papirus icon theme | GPL-3.0 | https://github.com/PapirusDevelopmentTeam/papirus-icon-theme |
| Inter, Noto and JetBrains Mono fonts | SIL OFL 1.1 | their upstream projects |

Ubuntu is a trademark of Canonical Ltd. Canonical's intellectual property policy sets conditions for redistributing modified versions of Ubuntu under another name; read it before publishing an ISO: https://ubuntu.com/legal/intellectual-property-policy

## Not included

WacOS contains no Apple software, libraries, icons, wallpapers, fonts or sounds, and no part of macOS. It is not affiliated with Apple Inc.
