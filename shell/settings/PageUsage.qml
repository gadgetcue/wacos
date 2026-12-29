import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Data Usage: what each adapter has received and sent since the computer was started.
ColumnLayout {
	id: up
	property var win
	spacing: 0
	SetData { id: net; topic: "network"; every: 3000 }
	function human(b) { const u = ["bytes", "KB", "MB", "GB", "TB"]; let i = 0; while (b >= 1000 && i < 4) { b /= 1000; i++ } return (i ? b.toFixed(b < 10 ? 1 : 0) : b) + " " + u[i] }
	readonly property var devices: (net.info.devices || []).filter(d => d.rx + d.tx > 0)
	Repeater {
		model: up.devices
		SetGroup {
			id: g
			required property var modelData
			required property int index
			atTop: index === 0
			title: modelData.type === "wifi" ? "Wi-Fi" : modelData.type === "ethernet" ? "Ethernet" : modelData.device
			SetRow { first: true; label: "Received"; value: up.human(g.modelData.rx) }
			SetRow { label: "Sent"; value: up.human(g.modelData.tx) }
		}
	}
	SetGroup { visible: up.devices.length === 0; atTop: true; SetRow { first: true; label: net.ready ? "Nothing has been sent or received yet" : "Looking…" } }
	SetNote { text: net.info.uptime ? "Counted since the computer was started, " + (net.info.uptime > 7200 ? Math.round(net.info.uptime / 3600) + " hours" : Math.max(1, Math.round(net.info.uptime / 60)) + (net.info.uptime < 90 ? " minute" : " minutes")) + " ago." : "" }
}
