import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Printers & Scanners.
ColumnLayout {
	property var win
	id: prp
	spacing: 0
	property var list: []
	Process {
		running: true
		command: ["sh", "-c", "LANG=C lpstat -e 2>/dev/null"]
		stdout: StdioCollector { onStreamFinished: prp.list = text.split("\n").filter(l => l) }
	}
	SetGroup {
		atTop: true
		Repeater {
			model: prp.list
			SetRow {
				id: pr
				required property string modelData
				required property int index
				first: index === 0; label: modelData
				WButton { text: "Print Queue"; onClicked: Shell.run(["xdg-open", "http://localhost:631/printers/" + pr.modelData]) }
			}
		}
		SetRow { visible: prp.list.length === 0; first: true; label: "No printers have been added" }
	}
}
