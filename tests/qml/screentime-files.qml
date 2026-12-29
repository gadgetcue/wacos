// Screen Time is recorded twice, by Settings and by the widgets, in two forms. The widgets must not read
// Settings' record as their own (and then save over it), but do take over what they had counted before.
import QtQuick
import Quickshell
import Quickshell.Io
import "shell"

ShellRoot {
	id: root
	Process {
		running: true
		command: ["sh", "-c", "d=\"${XDG_DATA_HOME:-$HOME/.local/share}/wacos\"; mkdir -p \"$d\"; printf '{\"days\":{},\"2026-12-20\":{\"apps\":{\"Web\":60},\"hours\":[]}}' > \"$d/screentime.json\""]
		onExited: { WidgetData.screenOn; wait.start() }
	}
	Timer {
		id: wait; interval: 1500
		onTriggered: {
			const k = Object.keys(WidgetData.screen)
			console.log((k.length === 1 && k[0] === "2026-12-20" ? "PASS " : "FAIL ") + "the widgets keep their own days only: " + JSON.stringify(k))
			Qt.quit()
		}
	}
}
