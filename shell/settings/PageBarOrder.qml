import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

import Quickshell.Services.SystemTray

// The order of the items on the right of the menu bar, and the icons apps put there.
ColumnLayout {
	id: op
	property var win
	spacing: 0
	readonly property var names: ({ readouts: "Readouts (CPU, memory and so on)", tray: "Icons of other apps", weather: "Weather", worldclock: "World Clock", calendar: "Calendar", bt: "Bluetooth", sound: "Sound", network: "Wi-Fi or network", battery: "Battery", dictation: "Dictation", search: "Spotlight", cc: "Control Centre", bell: "Notification Centre" })
	readonly property var standard: ["readouts", "tray", "weather", "worldclock", "calendar", "bt", "sound", "network", "battery", "dictation", "search", "cc", "bell"]
	readonly property var kept: (Prefs.opt("bar-order", []) || []).filter(i => standard.indexOf(i) >= 0)
	readonly property var order: standard.filter(i => kept.indexOf(i) < 0).concat(kept)
	function move(i, by) { const l = order.slice(), it = l.splice(i, 1)[0]; l.splice(i + by, 0, it); Prefs.setOpt("bar-order", l) }
	SetGroup {
		atTop: true
		title: "Order"
		note: "From left to right. The clock always stands at the right end."
		Repeater {
			model: op.order
			SetRow {
				id: r
				required property string modelData
				required property int index
				first: index === 0
				label: op.names[modelData]
				WButton { text: "Left"; enabled: r.index > 0; onClicked: op.move(r.index, -1) }
				WButton { text: "Right"; enabled: r.index < op.order.length - 1; onClicked: op.move(r.index, 1) }
			}
		}
		SetRow { label: ""; WButton { text: "Reset Order"; enabled: op.kept.length > 0; onClicked: Prefs.setOpt("bar-order", []) } }
	}
	SetGroup {
		title: "Icons of Other Apps"
		SetRow { first: true; label: "Show them in the menu bar"; WSwitch { on: Prefs.opt("bar-tray", true) !== false; onToggled: v => Prefs.setOpt("bar-tray", v) } }
		Repeater {
			model: SystemTray.items.values
			SetRow {
				id: tr
				required property var modelData
				readonly property var hidden: Prefs.opt("tray-hidden", []) || []
				label: modelData.title || modelData.id
				Image { width: 18; height: 18; sourceSize: Qt.size(36, 36); source: tr.modelData.icon; anchors.verticalCenter: parent.verticalCenter }
				WSwitch { enabled: Prefs.opt("bar-tray", true) !== false; on: tr.hidden.indexOf(tr.modelData.id) < 0; onToggled: v => Prefs.setOpt("tray-hidden", v ? tr.hidden.filter(i => i !== tr.modelData.id) : tr.hidden.concat([tr.modelData.id])) }
			}
		}
	}
}
