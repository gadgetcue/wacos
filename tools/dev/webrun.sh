#!/bin/bash
# Start the Web app from this checkout inside the headless desktop of tools/dev/websession.sh.
# Extra arguments are passed as environment settings, e.g. WACOS_WEB_URL=https://example.com
HERE="$(cd "$(dirname "$0")/../.." && pwd)"
"$HERE/tools/dev/websession.sh" run env LD_PRELOAD=/usr/lib/wacos/libwacosweb.so \
	QTWEBENGINE_CHROMIUM_FLAGS="--no-sandbox ${WEBFLAGS:-}" "$@" qs -p "$HERE/shell/app-web.qml"
