// A folder or picture whose name has "#", "?" or "%" must still be found. Run with tests/run.sh.
import QtQuick
import QtQml.Models
import Quickshell
import "shell"

ShellRoot {
	id: root
	readonly property var names: ["plain", "h#x", "q?x", "p%x", "s x", "p%41x"]
	property bool made: false
	Component.onCompleted: Quickshell.execDetached(["sh", "-c", "for d; do mkdir -p \"/tmp/paths-test/$d\"; echo > \"/tmp/paths-test/$d/f\"; done", "sh"].concat(names))
	Timer { interval: 600; running: true; onTriggered: root.made = true }
	Instantiator {
		id: all
		model: root.made ? root.names : []
		delegate: QtObject {
			required property string modelData
			property var list: UiFolder { path: "/tmp/paths-test/" + modelData }
		}
	}
	Timer {
		interval: 2000; running: true
		onTriggered: {
			for (let i = 0; i < all.count; i++) {
				const o = all.objectAt(i), got = o.list.count > 0 ? o.list.get(0, "filePath") : "nothing"
				console.log((got === "/tmp/paths-test/" + o.modelData + "/f" ? "PASS " : "FAIL ") + "folder " + o.modelData + ": " + got)
			}
			Qt.quit()
		}
	}
}
