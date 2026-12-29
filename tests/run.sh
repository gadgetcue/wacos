#!/bin/bash
# The tests. Plain Node for the script libraries, and, where a test folder with the shell runtime
# exists (see tools/dev/appshot.sh), the QML tests under a headless desktop.
#   tests/run.sh            everything        tests/run.sh js | py | qml
cd "$(dirname "$0")/.." || exit 1
fail=0
if [ "${1:-js}" = js ]; then node --test tests/js/*.test.js || fail=1; fi
if [ "${1:-py}" = py ]; then python3 -m unittest discover -q -s tests/py || fail=1; fi
if [ "${1:-qml}" = qml ]; then
	ROOT="${ROOT:-/home/user/build/testroot}"
	if [ -x "$ROOT/usr/bin/qs" ] || [ -x "$ROOT/usr/bin/quickshell" ]; then
		rm -rf "$ROOT/tmp/qmltest"; mkdir -p "$ROOT/tmp/qmltest"
		cp -r shell tests/qml/*.qml "$ROOT/tmp/qmltest/"
		for t in tests/qml/*.qml; do
			n=$(basename "$t")
			out=$(ROOT="$ROOT" tools/dev/appshot.sh "rm -rf /home/wacos/.local/share/wacos/test-*; timeout 40 qs -p /tmp/qmltest/$n >/tmp/qs-test.log 2>&1" 2>&1; cat "$ROOT/tmp/qs-test.log")
			echo "$out" | grep -o '\(PASS\|FAIL\) .*' | sort -u
			echo "$out" | grep -q 'FAIL ' && fail=1
			echo "$out" | grep -q 'PASS \|FAIL ' || { echo "FAIL $n did not run"; echo "$out" | tail -5; fail=1; }
		done
	else
		echo "QML tests skipped: no test folder at $ROOT"
	fi
fi
exit $fail
