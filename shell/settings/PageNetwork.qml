import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Network: every adapter and what it is connected to. The details are in the pages inside it.
ColumnLayout {
	id: np
	property var win
	spacing: 0
	SetData { id: net; topic: "network"; every: 5000 }
	readonly property var devices: net.info.devices || []
	readonly property var main: devices.find(d => d.connected) || null
	SetGroup {
		atTop: true
		Repeater {
			model: np.devices
			SetRow {
				id: dr
				required property var modelData
				required property int index
				first: index === 0
				icon: modelData.type === "wifi" ? "wifi" : modelData.type === "ethernet" ? "ethernet" : "web"
				tint: modelData.connected ? "#34c759" : "#8e8e93"
				label: modelData.type === "wifi" ? "Wi-Fi" : modelData.type === "ethernet" ? "Ethernet" : modelData.type
				detail: modelData.connected ? modelData.name + ", " + (modelData.address || "no address yet") : "Not connected (" + modelData.device + ")"
			}
		}
		SetRow { visible: np.devices.length === 0; first: true; label: net.ready ? "No network adapters were found" : "Looking…" }
	}
	SetGroup {
		title: "This Connection"
		visible: np.main !== null
		SetRow { first: true; label: "IP address"; value: np.main ? np.main.address || "None" : "" }
		SetRow { label: "Router"; value: np.main ? np.main.gateway || "None" : "" }
		SetRow { label: "DNS"; value: np.main ? np.main.dns || "None" : "" }
		SetRow { label: "Hardware address"; value: np.main ? np.main.mac || "" : "" }
		SetRow {
			label: "Metered connection"; detail: "Apps that ask hold back large downloads on this connection."
			WSwitch { on: np.main ? np.main.metered : false; onToggled: v => net.act(["metered", np.main.uuid, v]) }
		}
	}
	SetError { text: net.error }
}
