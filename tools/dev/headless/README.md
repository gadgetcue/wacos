# Headless app test

Runs one built-in app (Notes by default) on this machine's own processor inside the build root, under
sway's headless backend, and drives it with a virtual pointer and keyboard. Seconds per run, where the
emulator takes minutes. No glass or window corners here (those are KWin's): use it for behaviour and layout.

Needs in the build root: `sway grim wtype libwayland-dev gcc`, and `vp.c` built once in `/opt/vp`
(`wayland-scanner` on wlr-virtual-pointer-unstable-v1.xml, then `gcc vp.c vp-p.c -lwayland-client`).

- `up.sh` copies `shell/` in and (re)starts the session (`WIPE=1` forgets saved notes, `SCALE=2` for sharp pictures)
- `do.sh click X Y | rclick | dclick | type TEXT | key NAME | keys ctrl+shift+l | shot NAME | wait S`
  (coordinates are inside the window: set `WX`/`WY` to its top left corner; pictures land in /tmp)
- `x.sh 'command'` runs a command inside the session
