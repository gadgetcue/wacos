#!/bin/bash
# Runs inside the test VM as the desktop user: sets each system-backed option and reads it back.
export XDG_RUNTIME_DIR=/run/user/1000 WAYLAND_DISPLAY=wayland-0 QT_QPA_PLATFORM=wayland DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus
t() { wacos-setting set "$1" "$2"; got=$(wacos-setting get "$1" | python3 -c "import json,sys; print(list(json.load(sys.stdin).values())[0])"); echo "$1 set=$2 got=$got"; }
t tile-edges false; t tile-edges true; t tile-top false; t tile-top true
t shake-pointer false; t shake-pointer true
t key-repeat-rate 40; t key-repeat-delay 300; t pointer-size 48; t pointer-size 24
t sticky-keys true; t sticky-keys false; t key-layouts us,de; t key-layouts us
t desktops 3; t desktops 1
t mouse-speed 0.4; t mouse-left-handed true; t mouse-left-handed false; t mouse-natural true; t mouse-natural false; t mouse-accel false; t mouse-accel true
t pad-tap true
t default-browser org.gnome.Epiphany.desktop
t resolution 1280x800; sleep 3; t resolution 1440x900; t display-scale 125; sleep 2; t display-scale 100
wacos-setting options resolution | cut -c1-200; wacos-setting options refresh-rate; wacos-setting options timezone | cut -c1-80
wacos-setting get pad-found timezone time-auto computer-name firewall printers refresh-rate display-rotation
for e in genie scale off; do wacos-setting set min-effect $e; echo "min-effect $e: magiclamp=$(qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.isEffectLoaded magiclamp) squash=$(qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.isEffectLoaded squash)"; done; wacos-setting set min-effect genie
for e in glide fade off scale; do wacos-setting set open-effect $e; echo "open-effect $e: scale=$(qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.isEffectLoaded scale) glide=$(qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.isEffectLoaded glide) fade=$(qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.isEffectLoaded fade)"; done
wacos-setting set min-speed slow; grep -A2 "Effect-magiclamp" ~/.config/kwinrc; wacos-setting set min-speed normal
for f in deuteranopia inverted off; do wacos-setting set color-filter $f; echo "filter $f: cb=$(qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.isEffectLoaded colorblindnesscorrection) invert=$(qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.isEffectLoaded invert)"; done
wacos-setting set night-light true; grep -A6 NightColor ~/.config/kwinrc; wacos-setting set night-light false
wacos-setting set anim-effects false; grep AnimationDurationFactor ~/.config/kdeglobals; wacos-setting set anim-effects true
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.listOfEffects | tr '\n' ' '
