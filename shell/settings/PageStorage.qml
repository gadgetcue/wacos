import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Storage: what fills the disk, by kind.
ColumnLayout {
	id: stp
	property var win
	spacing: 0
	SetData { id: disk; topic: "storage" }
	readonly property var parts: disk.info.parts || []
	readonly property real total: disk.info.total || 1
	readonly property var tints: ({ "Applications": "#ff453a", "Documents": "#ff9f0a", "Downloads": "#ffd60a", "Photos": "#30d158", "Music": "#ff375f", "Videos": "#bf5af2", "Mac apps": "#64d2ff", "Windows apps": "#0a84ff", "Trash": "#ac8e68", "System and other files": "#8e8e93" })
	readonly property var folders: ({ "Documents": "Documents", "Downloads": "Downloads", "Photos": "Pictures", "Music": "Music", "Videos": "Videos", "Trash": ".local/share/Trash/files" })
	function human(b) { const u = ["bytes", "KB", "MB", "GB", "TB"]; let i = 0; while (b >= 1000 && i < 4) { b /= 1000; i++ } return (i ? b.toFixed(b < 10 ? 1 : 0) : b) + " " + u[i] }
	SetGroup {
		atTop: true
		SetRow { first: true; label: "This disk"; detail: disk.ready ? stp.human(stp.total - disk.info.free) + " used of " + stp.human(stp.total) : "Measuring…"; value: disk.ready ? stp.human(disk.info.free) + " free" : "" }
		Item {
			Layout.fillWidth: true; implicitHeight: 38
			Rectangle {
				id: bar
				x: 14; width: parent.width - 28; height: 22; radius: 6; color: Theme.fill
				Row {
					anchors { fill: parent; margins: 1 }
					spacing: 1
					Repeater {
						model: stp.parts
						Rectangle { required property var modelData; width: Math.max(2, (bar.width - 2 - stp.parts.length) * modelData.bytes / stp.total); height: 20; radius: 2; color: stp.tints[modelData.name] || "#8e8e93" }
					}
				}
			}
		}
	}
	SetGroup {
		title: "By Kind"
		Repeater {
			model: [...stp.parts].sort((a, b) => b.bytes - a.bytes)
			SetRow {
				id: sr
				required property var modelData
				required property int index
				first: index === 0; label: modelData.name; value: stp.human(modelData.bytes)
				Rectangle { width: 10; height: 10; radius: 5; color: stp.tints[sr.modelData.name] || "#8e8e93"; anchors.verticalCenter: parent.verticalCenter }
				WButton { visible: !!stp.folders[sr.modelData.name]; text: "Show"; onClicked: Shell.run(["wacos-app", "files", Quickshell.env("HOME") + "/" + stp.folders[sr.modelData.name]]) }
			}
		}
		SetRow { visible: !disk.ready; first: true; label: "Measuring…" }
	}
	SetGroup { SetRow { first: true; label: "Empty the Trash"; SetAsk { text: "Empty Trash…"; sure: "Delete for Good"; onConfirmed: { Shell.run(["wacos-fileop", "emptytrash"]); again.restart() } } } }
	Timer { id: again; interval: 2500; onTriggered: disk.reload() }
}
