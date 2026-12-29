//@ pragma UseQApplication
//@ pragma AppId org.wacos.LocalSend
import Quickshell
import Quickshell.Io
import QtQuick

// LocalSend: send files to, and receive them from, phones and computers nearby that run LocalSend
// (or MacDock). The network side is /usr/bin/wacos-localsend; it runs only while this window is open.
ShellRoot {
	AppWindow {
		id: win
		title: "LocalSend"
		head: 36
		implicitWidth: 440
		implicitHeight: 540
		minimumSize: Qt.size(440, 540)

		property string alias: ""
		property string saveTo: ""
		property var peers: []
		property var files: []
		property var offer: null
		property string status: "Looking for devices…"
		property real part: -1          // share of the running transfer done, -1 when there is none

		onOfferChanged: ask.open = !!offer
		function tell(o) { core.write(JSON.stringify(o) + "\n") }
		function add(path) { if (path && files.indexOf(path) < 0) files = files.concat(path) }
		function name(path) { return path.slice(path.replace(/\/$/, "").lastIndexOf("/") + 1) }
		function size(n) { return n > 1e9 ? (n / 1e9).toFixed(1) + " GB" : n > 1e6 ? (n / 1e6).toFixed(1) + " MB" : Math.max(1, Math.round(n / 1e3)) + " KB" }
		function heard(line) {
			let m; try { m = JSON.parse(line) } catch (e) { return }
			if (m.ev === "ready") { alias = m.alias; saveTo = m.where; status = "" }
			else if (m.ev === "peers") peers = m.list
			else if (m.ev === "offer") { offer = m; status = ""; expire.restart() }
			else if (m.ev === "progress") {
				part = m.total > 0 ? m.done / m.total : 0
				status = m.dir === "waiting" ? "Waiting for the other device to accept…" : (m.dir === "out" ? "Sending " : "Receiving ") + size(m.total) + "…"
			} else if (m.ev === "done") {
				part = -1; offer = null
				if (m.dir === "in") status = "Saved " + m.count + (m.count === 1 ? " file" : " files") + " in " + name(m.where)
				else if (m.dir === "out") { status = "Sent to " + m.where; files = [] }
				else status = ""
			} else if (m.ev === "error") { part = -1; offer = null; status = m.text }
		}
		Process {
			id: core
			running: true
			stdinEnabled: true
			command: ["wacos-localsend"]
			stdout: SplitParser { onRead: line => win.heard(line) }
			onExited: { win.part = -1; win.status = "LocalSend stopped. Close this window and open it again." }
		}
		Timer { id: expire; interval: 55000; onTriggered: win.offer = null }
		Component.onCompleted: add(Quickshell.env("WACOS_ARGS"))

		component Pill: Rectangle {
			id: pill
			property string text
			property bool primary: false
			signal picked()
			width: t.implicitWidth + 28; height: 30; radius: 15
			color: primary ? Theme.accent : pm.containsMouse ? Theme.fillStrong : Theme.fill
			Text { id: t; anchors.centerIn: parent; text: pill.text; color: pill.primary ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
			MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: pill.picked() }
		}
		component Heading: Text { color: Theme.text2; font { family: Theme.font; pixelSize: 12; weight: Font.Bold } }

		DropArea {
			anchors.fill: parent
			onDropped: e => { for (const u of e.urls) win.add(decodeURIComponent(String(u).replace(/^file:\/\//, ""))) }
		}
		Item {
			anchors { fill: parent; margins: 20; topMargin: 8 }
			Text { text: win.alias ? "This computer appears as “" + win.alias + "”" : ""; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }

			Heading { y: 30; text: "Files to send" }
			Rectangle {
				y: 50; width: parent.width; height: 130; radius: 14; color: Theme.fill
				Text { visible: win.files.length === 0; anchors.centerIn: parent; text: "Drop files here"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
				ListView {
					anchors { fill: parent; margins: 8 }
					clip: true; model: win.files
					delegate: Item {
						required property string modelData
						width: ListView.view.width; height: 26
						Text { x: 6; width: parent.width - 40; elide: Text.ElideMiddle; anchors.verticalCenter: parent.verticalCenter; text: win.name(modelData); color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
						Text { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } text: "✕"; color: Theme.text2; font.pixelSize: 12
							MouseArea { anchors { fill: parent; margins: -8 } onClicked: win.files = win.files.filter(f => f !== modelData) } }
					}
				}
			}
			Row {
				y: 190; spacing: 8
				Pill { text: "Add File…"; onPicked: panel.open([], p => win.add(p)) }
				Pill { text: "Add Folder…"; onPicked: panel.pickFolder(p => win.add(p)) }
			}

			Heading { y: 238; text: "Nearby devices" }
			Text {
				anchors.right: parent.right; y: 238
				text: "Search Again"; color: Theme.accent; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 }
				MouseArea { anchors { fill: parent; margins: -6 } onClicked: win.tell({ cmd: "scan" }) }
			}
			ListView {
				y: 258; width: parent.width; height: parent.height - 258 - 92; clip: true; spacing: 4
				model: win.peers
				delegate: Rectangle {
					required property var modelData
					width: ListView.view.width; height: 40; radius: 12
					color: rm.containsMouse ? Theme.fillStrong : Theme.fill
					Text { x: 14; anchors.verticalCenter: parent.verticalCenter; text: modelData.alias; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
					Text { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: win.files.length ? "Send" : modelData.ip; color: win.files.length ? Theme.accent : Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
					MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; onClicked: if (win.files.length && win.part < 0) win.tell({ cmd: "send", to: modelData.id, files: win.files }) }
				}
				Text { visible: win.peers.length === 0; y: 6; width: parent.width; wrapMode: Text.WordWrap; text: "Open LocalSend on the other device, on the same network."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
			}
			UiField { id: address; y: parent.height - 84; width: parent.width - 90; hint: "Add by address, e.g. 192.168.1.20"; onAccepted: text => { if (text.trim()) win.tell({ cmd: "add", ip: text.trim() }) } }
			Pill { anchors.right: parent.right; y: parent.height - 84; text: "Add"; onPicked: if (address.text.trim()) win.tell({ cmd: "add", ip: address.text.trim() }) }
			Text { y: parent.height - 40; width: parent.width - (win.part >= 0 ? 90 : 0); elide: Text.ElideRight; text: win.status; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
			Pill { visible: win.part >= 0; anchors.right: parent.right; y: parent.height - 46; text: "Cancel"; onPicked: { win.tell({ cmd: "cancel" }); win.part = -1; win.status = "Cancelled" } }
			Rectangle {
				visible: win.part >= 0
				y: parent.height - 8; width: parent.width; height: 5; radius: 2.5; color: Theme.fill
				Rectangle { width: parent.width * Math.max(0, win.part); height: parent.height; radius: 2.5; color: Theme.accent }
			}
		}
		UiFilePanel { id: panel }

		UiSheet {
			id: ask
			// Closing the question any other way is a no.
			onDismissed: if (win.offer) { win.tell({ cmd: "answer", id: win.offer.id, ok: false }); win.offer = null }
			cardWidth: 360; cardHeight: 210
			Text { x: 20; y: 18; width: parent.width - 40; wrapMode: Text.WordWrap; text: win.offer ? "“" + win.offer.from + "” wants to send you " + win.offer.count + (win.offer.count === 1 ? " file" : " files") + " (" + win.size(win.offer.size) + ")" : ""; color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.Bold } }
			Text { x: 20; y: 70; width: parent.width - 40; elide: Text.ElideMiddle; maximumLineCount: 3; wrapMode: Text.WrapAnywhere; text: win.offer ? win.offer.files.join(", ") : ""; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
			Row {
				anchors.right: parent.right; anchors.rightMargin: 20; y: 160; spacing: 8
				Pill { text: "Decline"; onPicked: { win.tell({ cmd: "answer", id: win.offer.id, ok: false }); win.offer = null } }
				Pill { text: "Accept"; primary: true; onPicked: { win.tell({ cmd: "answer", id: win.offer.id, ok: true }); win.part = 0; win.status = "Receiving…" } }
			}
		}
	}
}
