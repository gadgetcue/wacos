# Free Mac apps for testing the Mac layer

Real apps for testing the video and graphics work, chosen because their licences allow use on any
computer (all are open source) and each leans on a different part of the Mac layer. Download each from
its own site, as a .dmg, and install it the Mac way (open the .dmg, drag to Applications). Prefer the
Intel or universal build where one is offered; an Apple-silicon-only build goes through the translator.

| App | From | Leans on | Test |
|---|---|---|---|
| VLC | videolan.org | windows, OpenGL video output, sound, its own decoders | open an MP4, play, seek, full screen |
| HandBrake | handbrake.fr | CoreMedia, VideoToolbox (hardware encoder option), file panels | open a clip, encode 10 s with x264, then with "VideoToolbox" |
| IINA | iina.io | Swift runtime, Metal/OpenGL layer, modern AppKit | start it, open an MP4 |
| Blender | blender.org | Metal for everything on screen | start it, orbit the default cube, render one frame |
| GIMP | gimp.org | CoreGraphics, fonts, tablet and file panels (GTK on Mac) | start it, open a PNG, paint, export |

For each app report: does it install, does a window open, what works, and the log from
`~/.cache/wacos/mac/logs/<app id>.log` if it stops. `wacos-mac timing ~/Applications/<App>.app` gives its
start time.

Not allowed here: Final Cut and Xcode (Apple's licence limits them to Apple computers) and any app copy
from an unofficial source.
