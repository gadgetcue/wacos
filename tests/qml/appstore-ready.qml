// Apps read their saved settings as they start. The file has to be in by then, or they save empty ones over it.
// Run with tests/run.sh.
import QtQuick
import Quickshell
import Quickshell.Io
import "shell"

ShellRoot {
	id: root
	Component { id: store; AppStore { name: "test-ready" } }
	Process {
		running: true
		command: ["sh", "-c", "d=\"$HOME/.local/share/wacos\"; mkdir -p \"$d\"; printf '{\"items\":[],\"extra\":{\"album\":\"Trip\"}}' > \"$d/test-ready.json\""]
		onExited: {
			const s = store.createObject(root)
			console.log((s.ready && s.extra.album === "Trip" ? "PASS " : "FAIL ") + "saved settings are there as soon as the store is: " + JSON.stringify(s.extra))
			Qt.quit()
		}
	}
}
