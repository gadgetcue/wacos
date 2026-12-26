import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import ".."
import "../controls"

// Network: adapters and addresses.
ColumnLayout {
	property var win
	spacing: 0
	SetGroup {
		atTop: true
		Repeater {
			model: Networking.devices.values
			SetRow {
				required property var modelData
				required property int index
				first: index === 0
				label: (modelData.type === DeviceType.Wifi ? "Wi-Fi" : "Ethernet") + " (" + modelData.name + ")"
				detail: modelData.address || ""
				value: modelData.connected ? "Connected" : "Not connected"
			}
		}
		SetRow { visible: Networking.devices.values.length === 0; first: true; label: "No network adapters were found" }
	}
	SetGroup {
		title: "Details"
		SetRow { first: true; label: "IP address"; value: win.facts.ip || "None" }
		SetRow { label: "Computer name"; value: win.facts.host || "" }
	}
}
