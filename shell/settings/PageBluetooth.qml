import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import ".."
import "../controls"

// Bluetooth: the switch and the devices.
ColumnLayout {
	property var win
	id: bp
	spacing: 0
	readonly property var adapter: Bluetooth.defaultAdapter
	readonly property bool live: adapter !== null && adapter.enabled
	onLiveChanged: if (live) adapter.discovering = true
	Component.onDestruction: if (live) adapter.discovering = false
	SetGroup {
		atTop: true
		SetRow {
			first: true; label: "Bluetooth"
			detail: bp.adapter ? (bp.adapter.enabled ? "This computer is discoverable as “" + bp.adapter.name + "” while this page is open" : "") : "No Bluetooth adapter was found on this computer"
			WSwitch { on: bp.adapter ? bp.adapter.enabled : false; onToggled: v => { if (bp.adapter) bp.adapter.enabled = v } }
		}
	}
	SetGroup {
		title: "Devices"
		visible: bp.adapter !== null && bp.adapter.enabled
		Repeater {
			model: bp.adapter ? [...bp.adapter.devices.values].sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired)) : []
			SetRow {
				id: dr
				required property var modelData
				required property int index
				first: index === 0
				label: modelData.name || modelData.address
				detail: modelData.connected ? ("Connected" + (modelData.batteryAvailable ? ", battery " + Math.round(modelData.battery * 100) + "%" : "")) : (modelData.pairing ? "Pairing…" : (modelData.paired ? "Not connected" : ""))
				WButton {
					text: dr.modelData.connected ? "Disconnect" : (dr.modelData.paired ? "Connect" : "Pair")
					onClicked: {
						if (dr.modelData.connected) dr.modelData.disconnect()
						else if (dr.modelData.paired) dr.modelData.connect()
						else { dr.modelData.trusted = true; dr.modelData.pair() }
					}
				}
				WButton { visible: dr.modelData.paired; text: "Forget"; onClicked: dr.modelData.forget() }
			}
		}
		SetRow { visible: !bp.adapter || bp.adapter.devices.values.length === 0; first: true; label: "Looking for devices…" }
		SetRow {
			label: bp.adapter && bp.adapter.discovering ? "Searching for devices…" : "New devices"
			detail: "Put the new device into pairing mode first."
			WButton { text: "Search Again"; enabled: !again.running; onClicked: { bp.adapter.discovering = false; again.start() } }
		}
	}
	Timer { id: again; interval: 800; onTriggered: if (bp.adapter && bp.adapter.enabled) bp.adapter.discovering = true }
	SetData { id: disks; topic: "drives"; every: 4000 }
	SetGroup {
		title: "Drives"
		Repeater {
			model: disks.info.list || []
			SetRow {
				id: kr
				required property var modelData
				required property int index
				first: index === 0
				label: modelData.name
				detail: (modelData.size / 1e9).toFixed(1) + " GB" + (modelData.mounted ? ", in use" : "")
				WButton { visible: kr.modelData.mounted !== ""; text: "Show"; onClicked: Shell.run(["wacos-app", "files", kr.modelData.mounted]) }
				WButton { text: "Eject"; enabled: !disks.busy; onClicked: disks.act(["eject", kr.modelData.disk]) }
			}
		}
		SetRow { visible: (disks.info.list || []).length === 0; first: true; label: "No removable drives are connected" }
	}
	SetError { text: disks.error }
}
