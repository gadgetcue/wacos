import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Hotspot: shares this computer's internet over Wi-Fi.
ColumnLayout {
	id: hp
	property var win
	spacing: 0
	SetData { id: spot; topic: "hotspot"; onInfoChanged: if (!name.input.activeFocus) name.text = info.name || "" }
	SetGroup {
		atTop: true
		note: "Other devices then see this computer as a Wi-Fi network. Wi-Fi itself cannot be used to go online at the same time on most adapters."
		SetRow {
			first: true; label: "Hotspot"
			detail: spot.info.adapter ? (spot.busy ? "One moment…" : "") : "This needs a Wi-Fi adapter"
			WSwitch { enabled: spot.info.adapter === true && !spot.busy; on: spot.info.on === true; onToggled: v => { spot.act(["hotspot", v, name.text, word.text]); on = Qt.binding(() => spot.info.on === true) } }
		}
		SetRow { label: "Network name"; WField { id: name; enabled: !spot.info.on } }
		SetRow { label: "Password"; detail: "8 characters or more"; WField { id: word; secret: true; enabled: !spot.info.on } }
	}
	SetError { text: spot.error }
}
