import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// IP address and DNS of the connection in use.
ColumnLayout {
	id: ap
	property var win
	spacing: 0
	SetData { id: net; topic: "network"; onInfoChanged: ap.fill() }
	readonly property var main: (net.info.devices || []).find(d => d.connected) || null
	property bool automatic: true
	property bool dnsAuto: true
	function fill() {
		if (!main) return
		automatic = main.automatic; dnsAuto = main.dnsAutomatic
		address.text = main.address || ""; mask.text = main.mask || "255.255.255.0"; router.text = main.gateway || ""; servers.text = main.dns || ""
	}
	SetGroup {
		atTop: true
		SetRow { first: true; label: ap.main ? "Connection" : "Not connected"; value: ap.main ? ap.main.name : "" }
	}
	SetGroup {
		visible: ap.main !== null
		title: "IP Address"
		SetRow {
			first: true; label: "Get an address automatically"
			WSwitch { on: ap.automatic; onToggled: v => { ap.automatic = v; if (v && !ap.main.automatic) net.act(["ip-auto", ap.main.uuid]) } }
		}
		SetRow { label: "IP address"; WField { id: address; enabled: !ap.automatic } }
		SetRow { label: "Subnet mask"; WField { id: mask; enabled: !ap.automatic } }
		SetRow { label: "Router"; WField { id: router; enabled: !ap.automatic } }
		SetRow {
			visible: !ap.automatic
			label: net.busy ? "Applying…" : ""; detail: "The connection drops for a moment."
			WButton { primary: true; text: "Apply"; enabled: !net.busy; onClicked: net.act(["ip-manual", ap.main.uuid, address.text, mask.text, router.text, servers.text]) }
		}
	}
	SetGroup {
		visible: ap.main !== null
		title: "DNS"
		note: "DNS servers turn names such as example.org into addresses. Put a comma between two."
		SetRow {
			first: true; label: "Use the network's DNS servers"
			WSwitch { on: ap.dnsAuto; onToggled: v => { ap.dnsAuto = v; if (v) net.act(["dns", ap.main.uuid, ""]) } }
		}
		SetRow {
			label: "DNS servers"
			WField { id: servers; enabled: !ap.dnsAuto; placeholder: "1.1.1.1, 9.9.9.9" }
			WButton { visible: !ap.dnsAuto; text: "Apply"; enabled: !net.busy && servers.text.length > 0; onClicked: net.act(["dns", ap.main.uuid, servers.text]) }
		}
	}
	SetError { text: net.error }
}
