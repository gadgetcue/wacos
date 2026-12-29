import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Keyboard Shortcuts: click a combination and press the new one.
ColumnLayout {
	id: kp
	property var win
	spacing: 0
	property var keys: ({})
	readonly property var groups: [
		{ title: "WacOS", rows: [["key-spotlight", "Spotlight"], ["key-launchpad", "Applications (Launchpad)"], ["key-lock", "Lock Screen"], ["key-settings", "System Settings"], ["key-screenshot", "Take a screenshot"], ["key-calculator", "Calculator"], ["key-force-quit", "Force an app to quit"]] },
		{ title: "Desktops", rows: [["key-mission", "Mission Control"], ["key-desktop", "Show Desktop"], ["key-prev-desktop", "Move left a desktop"], ["key-next-desktop", "Move right a desktop"]] },
		{ title: "Windows", rows: [["key-fill", "Fill the screen"], ["key-tile-left", "Tile to the left half"], ["key-tile-right", "Tile to the right half"]] }
	]
	Process {
		id: reader
		running: true
		command: ["wacos-setting", "get"].concat(...kp.groups.map(g => g.rows.map(r => r[0])))
		stdout: StdioCollector { onStreamFinished: { try { kp.keys = JSON.parse(text) } catch (e) {} } }
	}
	Process { id: writer; onExited: reader.running = true }
	Repeater {
		model: kp.groups
		SetGroup {
			id: g
			required property var modelData
			required property int index
			atTop: index === 0
			title: modelData.title
			Repeater {
				model: g.modelData.rows
				SetRow {
					id: kr
					required property var modelData
					required property int index
					first: index === 0
					label: modelData[1]
					WKeys { value: kp.keys[kr.modelData[0]] || 0; onPicked: n => { writer.command = ["wacos-setting", "set", kr.modelData[0], String(n)]; writer.running = true } }
				}
			}
		}
	}
	SetNote { text: "Click a combination, then press the new keys. Delete removes it. A combination that is already in this list moves to its new place." }
}
