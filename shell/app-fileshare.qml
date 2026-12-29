//@ pragma UseQApplication
//@ pragma AppId org.wacos.FileShare
import Quickshell
import Quickshell.Io
import QtQuick

// File Share: scan the code with a phone on the same network, then take the files offered here or send
// files to this computer (they land in Downloads). The serving is done by /usr/bin/wacos-share, which
// runs only while this window is open.
ShellRoot {
	AppWindow {
		id: win
		title: "File Share"
		implicitWidth: 720
		implicitHeight: 480
		minimumSize: Qt.size(560, 400)

		property var files: []
		property var log: []
		property string url: ""
		property var qr: []
		property bool online: true
		property string status: "Waiting for the other device"
		function note(t, path) { log = [{ text: t, path: path || "" }].concat(log).slice(0, 30) }
		function send() { if (server.running) server.write(JSON.stringify({ files: files }) + "\n") }
		function add(paths) { files = files.concat(paths.filter(p => files.indexOf(p) < 0)); send() }
		function drop(p) { files = files.filter(x => x !== p); send() }
		// Files handed over at the start or later (the Island's shelf, Share), one path a line.
		function offer(lines) { add(String(lines || "").split("\n").filter(p => p.startsWith("/"))) }
		Component.onCompleted: offer(Quickshell.env("WACOS_ARGS"))
		IpcHandler { target: "share"; function add(paths: string): void { win.offer(paths) } }
		Process { id: spawn }
		function launch(cmd) { spawn.command = cmd; spawn.startDetached() }
		Process {
			id: server
			command: ["wacos-share"]
			running: true
			stdinEnabled: true
			stdout: SplitParser {
				onRead: line => {
					let v; try { v = JSON.parse(line) } catch (e) { return }
					if (v.url) { win.url = v.url; win.qr = v.qr; win.online = v.network; win.send() }
					else if (v.error) win.status = v.error
					else if (v.event === "sending") win.status = "Sending " + v.name
					else if (v.event === "sent") { win.status = "Sent " + v.name; win.note("Sent " + v.name) }
					else if (v.event === "receiving") win.status = "Receiving " + v.name
					else if (v.event === "received") { win.status = "Received " + v.name; win.note("Received " + v.name, v.path); win.launch(["notify-send", "File Share", "Received " + v.name]) }
					else if (v.event === "stopped") win.status = "Receiving stopped: " + v.name
				}
			}
		}

		Item {
			id: root
			anchors.fill: parent
			focus: true
			Shortcut { sequence: "Ctrl+O"; onActivated: picker.open([], p => win.add([p])) }

			Item {
				id: left
				width: 270; height: parent.height
				SidePanel {}
				Column {
					anchors { horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: 4; verticalCenter: parent.verticalCenter; verticalCenterOffset: 8 }
					width: 220; spacing: 10
					Rectangle {
						anchors.horizontalCenter: parent.horizontalCenter
						width: 200; height: 200; radius: 22; color: "#ffffff"
						scale: win.qr.length > 0 ? 1 : 0.94; opacity: win.qr.length > 0 ? 1 : 0.4
						Behavior on scale { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
						Behavior on opacity { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
						Canvas {
							id: code
							anchors { fill: parent; margins: 8 }
							onPaint: {
								const c = getContext("2d"); c.clearRect(0, 0, width, height)
								const n = win.qr.length; if (!n) return
								const k = width / n
								c.fillStyle = "#000000"
								for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) if (win.qr[y][x] === "1") c.fillRect(x * k, y * k, k + 0.4, k + 0.4)
							}
							Connections { target: win; function onQrChanged() { code.requestPaint() } }
						}
					}
					Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; text: win.online ? "Scan with a phone on the same Wi-Fi" : "Connect this computer to the same Wi-Fi as the other device"; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
					Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WrapAnywhere; text: win.url; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 10 } }
					UiButton { anchors.horizontalCenter: parent.horizontalCenter; text: "Copy Link"; icon: "copy"; height: 30; fontSize: 12; enabled: win.url !== ""; onClicked: win.launch(["wl-copy", "--", win.url]) }
				}
			}

			Item {
				anchors { left: left.right; right: parent.right; top: parent.top; bottom: parent.bottom; leftMargin: 18; rightMargin: 18; topMargin: 14; bottomMargin: 14 }
				Text { text: "Files to Send"; color: Theme.text; font { family: Theme.font; pixelSize: 17; weight: Font.ExtraBold } }
				UiButton { anchors.right: parent.right; y: -3; text: "Add Files…"; icon: "plus"; height: 30; fontSize: 12; onClicked: picker.open([], p => win.add([p])) }
				Rectangle {
					id: box
					y: 36; width: parent.width; height: parent.height - 190; radius: 22; color: drop.containsDrag ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.15) : win.card
					Behavior on color { ColorAnimation { duration: Theme.fast } }
					Text { anchors.centerIn: parent; visible: win.files.length === 0; horizontalAlignment: Text.AlignHCenter; text: "Drop files here\nor use Add Files"; color: Theme.text2; lineHeight: 1.3; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
					ListView {
						anchors { fill: parent; margins: 8 }
						clip: true; model: win.files
						add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.normal } NumberAnimation { property: "y"; from: -16; duration: Theme.normal; easing.type: Easing.OutCubic } }
						delegate: Item {
							id: fr
							required property string modelData
							width: ListView.view.width; height: 36
							Ico { x: 6; anchors.verticalCenter: parent.verticalCenter; name: "doc"; size: 16; color: Theme.accent }
							Text { x: 30; width: parent.width - 70; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideMiddle; text: fr.modelData.split("/").pop(); color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
							UiTool { anchors { right: parent.right; verticalCenter: parent.verticalCenter } icon: "x"; onClicked: win.drop(fr.modelData) }
						}
					}
					DropArea { id: drop; anchors.fill: parent; onDropped: d => { if (d.hasUrls) win.add(d.urls.map(u => decodeURIComponent(String(u).replace("file://", "")))) } }
				}
				Text { id: st; anchors { top: box.bottom; topMargin: 10 } width: parent.width; elide: Text.ElideMiddle; text: win.status; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Bold } }
				ListView {
					anchors { top: st.bottom; topMargin: 6; left: parent.left; right: parent.right; bottom: parent.bottom }
					clip: true; model: win.log
					delegate: Item {
						id: lg
						required property var modelData
						width: ListView.view.width; height: 28
						Text { width: parent.width - 80; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideMiddle; text: lg.modelData.text; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
						UiButton { visible: lg.modelData.path !== ""; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: "Show"; height: 24; fontSize: 11; onClicked: win.launch(["wacos-app", "files", lg.modelData.path]) }
					}
				}
			}
			UiFilePanel { id: picker }
		}
	}
}
