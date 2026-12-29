import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

import QtQuick.Dialogs

// VPN: the connections this computer knows, and adding one from its file.
ColumnLayout {
	id: vp
	property var win
	spacing: 0
	SetData { id: vpn; topic: "vpn"; every: 5000 }
	readonly property var list: vpn.info.list || []
	readonly property var proton: Shell.apps.find(e => /proton.?vpn/i.test(e.id)) || null
	SetGroup {
		Repeater {
			model: vp.list
			SetRow {
				id: vr
				required property var modelData
				required property int index
				first: index === 0
				label: modelData.name
				detail: modelData.active ? "Connected" : modelData.type === "wireguard" ? "WireGuard" : "OpenVPN"
				WButton { text: "Remove"; enabled: !vpn.busy; onClicked: vpn.act(["forget", vr.modelData.uuid]) }
				WSwitch { on: vr.modelData.active; enabled: !vpn.busy; onToggled: v => vpn.act([v ? "connection-up" : "connection-down", vr.modelData.uuid]) }
			}
		}
		SetRow { visible: vp.list.length === 0; first: true; label: vpn.ready ? "No VPN has been added" : "Looking…" }
		SetRow {
			label: "Add a VPN"; detail: "Choose the file your VPN service gives you: .conf for WireGuard, .ovpn for OpenVPN."
			WButton { text: "Add…"; enabled: !vpn.busy; onClicked: pick.open() }
		}
	}
	FileDialog { id: pick; title: "Choose a VPN file"; nameFilters: ["VPN files (*.conf *.ovpn)"]; onAccepted: vpn.act(["vpn-import", decodeURIComponent(String(selectedFile).replace("file://", ""))]) }
	SetError { text: vpn.error }
	SetGroup {
		title: "VPN Apps"
		visible: vpn.info.warp === true || vp.proton !== null
		SetRow { visible: vpn.info.warp === true; first: true; label: "Cloudflare WARP"; WSwitch { on: vpn.info.warpOn === true; onToggled: v => vpn.act(["warp", v]) } }
		SetRow { visible: vp.proton !== null; first: vpn.info.warp !== true; label: "Proton VPN"; WButton { text: "Open"; onClicked: Shell.start(vp.proton) } }
	}
	SetGroup {
		title: "Ads and Trackers"
		note: "Uses the public DNS servers of AdGuard for the connection in use. They then see the names of the sites this computer opens, in place of your internet provider's servers."
		SetRow {
			first: true; label: "Block ads and trackers"
			detail: vp.line ? "" : "Not connected"
			WSwitch { enabled: vp.line !== null && !net.busy; on: vp.line !== null && vp.line.dns.indexOf("94.140.14.14") >= 0; onToggled: v => net.act(["dns", vp.line.uuid, v ? "94.140.14.14, 94.140.15.15" : ""]) }
		}
	}
	SetData { id: net; topic: "network" }
	readonly property var line: (net.info.devices || []).find(d => d.connected) || null
	SetError { text: net.error }
}
