import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Storage.
ColumnLayout {
	property var win
	id: stp
	spacing: 0
	property var parts: []
	property var disk: ({ used: 0, size: 1, free: "" })
	Process {
		running: true
		command: ["sh", "-c", "df -B1 --output=used,size,avail \"$HOME\" | tail -1; cd \"$HOME\" && for d in Documents Downloads Pictures Music Videos Desktop Applications .local/share/Trash; do [ -d \"$d\" ] && printf '%s\\t%s\\n' \"$(du -sb \"$d\" 2>/dev/null | cut -f1)\" \"$d\"; done"]
		stdout: StdioCollector {
			onStreamFinished: {
				const lines = text.split("\n").filter(l => l)
				const d = lines[0].trim().split(/\s+/).map(Number)
				stp.disk = { used: d[0], size: d[1], free: stp.human(d[2]) }
				stp.parts = lines.slice(1).map(l => { const f = l.split("\t"); return { bytes: Number(f[0]), name: f[1] === ".local/share/Trash" ? "Trash" : f[1] } }).sort((a, b) => b.bytes - a.bytes)
			}
		}
	}
	function human(b) { const u = ["bytes", "KB", "MB", "GB", "TB"]; let i = 0; while (b >= 1000 && i < 4) { b /= 1000; i++ } return (i ? b.toFixed(b < 10 ? 1 : 0) : b) + " " + u[i] }
	SetGroup {
		atTop: true
		SetRow { first: true; label: "This disk"; detail: stp.human(stp.disk.used) + " used of " + stp.human(stp.disk.size); value: stp.disk.free + " free" }
		Item {
			Layout.fillWidth: true; implicitHeight: 26
			Rectangle {
				x: 14; width: parent.width - 28; height: 10; radius: 5; color: Theme.fill
				Rectangle { width: parent.width * Math.min(1, stp.disk.used / stp.disk.size); height: 10; radius: 5; color: stp.disk.used / stp.disk.size > 0.9 ? "#ff453a" : Theme.accent }
			}
		}
	}
	SetGroup {
		title: "Your Folders"
		Repeater {
			model: stp.parts
			SetRow {
				id: sr
				required property var modelData
				required property int index
				first: index === 0; label: modelData.name; value: stp.human(modelData.bytes)
				WButton { text: "Show"; onClicked: Shell.run(["wacos-app", "files", Quickshell.env("HOME") + "/" + (sr.modelData.name === "Trash" ? ".local/share/Trash/files" : sr.modelData.name)]) }
			}
		}
	}
}
