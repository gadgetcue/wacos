#!/bin/bash
# Test helper: run the session with only the named shell parts and report crashes.
# usage: bisect.sh Wallpaper MenuBar ...
cd "$(dirname "$0")/../.."
mkdir -p .bisect
{ echo '//@ pragma UseQApplication'; echo 'import Quickshell'; echo 'import QtQuick'; echo 'ShellRoot {'; for c in "$@"; do echo "	$c {}"; done; echo '}'; } > .bisect/shell.qml
python3 tools/dev/vmrun.py 'set +H; sed -i "s|^SHELL_DIR=.*|SHELL_DIR=/mnt/wacos/.bisect|" /usr/libexec/wacos-session-startup; systemctl stop greetd; pkill -9 -u wacos; rm -f /run/greetd.run; dmesg -C; systemctl start greetd; sleep '"${WAIT:-70}"'; echo segfaults=$(dmesg | grep -c segfault); ps -eo etimes,args | grep -E "kwin_wayland |qs " | grep -v grep | cut -c1-60' 200 | tail -4
