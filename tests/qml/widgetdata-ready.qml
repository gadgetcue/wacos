// The first thing to touch the desktop's saved lists can be a change (a new sticky widget asks for its note as
// it appears). The file has to be in by then, or one entry is saved over everything in it. Run with tests/run.sh.
import QtQuick
import Quickshell
import Quickshell.Io
import "shell"

ShellRoot {
	Process {
		running: true
		command: ["sh", "-c", "d=\"${XDG_DATA_HOME:-$HOME/.local/share}/wacos\"; mkdir -p \"$d\"; printf '{\"items\":[{\"id\":\"s1\",\"text\":\"keep me\"}],\"extra\":{}}' > \"$d/stickies.json\""]
		onExited: {
			WidgetData.newSticky("#ffd60a")
			const t = WidgetData.stickies.map(s => s.text)
			console.log((t.length === 2 && t[0] === "keep me" ? "PASS " : "FAIL ") + "a new sticky keeps the saved ones: " + JSON.stringify(t))
			Qt.quit()
		}
	}
}
