# DaVinci Resolve on WacOS

Checked on 26 December 2026. Current version: DaVinci Resolve 21.2.2 (free) from Blackmagic Design.

## Which version to use

| Version | Route in WacOS | Outlook |
|---|---|---|
| Linux | runs directly | The one to use. Blackmagic builds it for Rocky Linux; `wacos-resolve-install` adapts it. |
| Mac | Mac app layer | A later experiment. Resolve draws and computes everything with Metal; nobody has reported it starting. |
| Windows | Wine | Not expected to work: it needs GPU computing that Wine does not pass through. |

## What the computer needs (Blackmagic's requirements for Linux)

- A separate graphics card with 4 GB of memory, with CUDA 12.8 or OpenCL 1.2. Built-in graphics is not accepted.
- NVIDIA driver 580.119.02 or newer. Ubuntu 26.10 offers `nvidia-driver-620-open`.
- 32 GB of memory asked for; 16 GB works for small projects.
- It cannot run in VirtualBox or any other virtual machine: there is no GPU computing there. It needs WacOS
  started on the real computer (installed, or from the USB stick with the driver in the image).

## Limits of the free version on Linux

- It cannot open H.264 or H.265 video or AAC sound (phone and camera files, most downloads). This is
  Blackmagic's limit, not ours. `wacos-resolve-install convert file.mp4` makes a DNxHR copy it opens.
- Export up to Ultra HD at 60 frames a second. One graphics card.

## Steps

1. Download "DaVinci Resolve 21" (free), Linux, from https://www.blackmagicdesign.com/products/davinciresolve .
   The page asks for a name and e-mail address; this has to be done by the person, and the file may not be
   passed on.
2. `wacos-resolve-install check` : says whether the graphics driver and card are ready.
3. `wacos-resolve-install ~/Downloads/DaVinci_Resolve_21.2.2_Linux.zip` : installs the libraries, runs
   Blackmagic's installer, sets aside four old libraries it brings along (GLib 2.68 clashes with the system's).
4. Open DaVinci Resolve from Applications.

## What to report from a test

- Output of `wacos-resolve-install check`.
- Does the window open? If not: the last 40 lines of `~/.local/share/DaVinciResolve/logs/ResolveDebug.txt`
  and the output of `/opt/resolve/bin/resolve` started from a terminal.
- New project, import a converted clip, play it on the timeline, export 10 seconds. Note what fails.

Not tested yet: the helper has only been run where no graphics driver and no Resolve download exist.
