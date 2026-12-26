import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import ".."
import "../controls"

// Wi-Fi: the switch, the networks in reach and joining one.
ColumnLayout {
	property var win
	id: wp
	spacing: 0
	readonly property var device: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
	readonly property var nets: device ? [...device.networks.values].sort((a, b) => (b.connected - a.connected) || (b.signalStrength - a.signalStrength)) : []
	property var asking: null
	Binding { target: wp.device; property: "scannerEnabled"; value: true; when: wp.device !== null }
	SetGroup {
		atTop: true
		SetRow {
			first: true; label: "Wi-Fi"
			detail: !Networking.wifiHardwareEnabled ? "Turned off by a hardware switch" : (wp.device ? "" : "No Wi-Fi adapter was found on this computer")
			WSwitch { on: Networking.wifiEnabled && wp.device !== null; opacity: wp.device ? 1 : 0.45; onToggled: v => Networking.wifiEnabled = v }
		}
	}
	SetGroup {
		title: "Networks"
		visible: Networking.wifiEnabled && wp.device !== null
		Repeater {
			model: wp.nets
			SetRow {
				id: nr
				required property var modelData
				required property int index
				first: index === 0
				label: modelData.name
				detail: modelData.connected ? "Connected" : (modelData.stateChanging ? "Connecting…" : (modelData.security === WifiSecurityType.Open ? "Open network" : (modelData.known ? "Saved" : "")))
				Ico { anchors.verticalCenter: parent.verticalCenter; visible: nr.modelData.security !== WifiSecurityType.Open; name: "lock"; size: 14; color: SetUi.dim }
				Ico { anchors.verticalCenter: parent.verticalCenter; name: "wifi"; size: 16; color: Theme.text; opacity: 0.35 + 0.65 * nr.modelData.signalStrength }
				WButton {
					text: nr.modelData.connected ? "Disconnect" : "Connect"
					onClicked: {
						if (nr.modelData.connected) nr.modelData.disconnect()
						else if (nr.modelData.known || nr.modelData.security === WifiSecurityType.Open) nr.modelData.connect()
						else wp.asking = nr.modelData
					}
				}
				WButton { visible: nr.modelData.known; text: "Forget"; onClicked: nr.modelData.forget() }
			}
		}
		SetRow { visible: wp.nets.length === 0; first: true; label: "Looking for networks…" }
	}
	SetGroup {
		title: wp.asking ? "Password for “" + wp.asking.name + "”" : ""
		visible: wp.asking !== null
		SetRow {
			first: true; label: "Password"
			WField {
				id: psk
				width: 240; secret: true; placeholder: "Password"
				// Ready for typing as soon as the password row appears.
				onVisibleChanged: if (visible) input.forceActiveFocus()
				onAccepted: join.clicked()
			}
			WButton { text: "Cancel"; onClicked: { psk.text = ""; wp.asking = null } }
			WButton { id: join; primary: true; enabled: psk.text.length >= 8; text: "Join"; onClicked: { if (psk.text.length >= 8) { wp.asking.connectWithPsk(psk.text); psk.text = ""; wp.asking = null } } }
		}
	}
}
