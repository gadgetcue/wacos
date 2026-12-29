//@ pragma UseQApplication
//@ pragma AppId org.wacos.Phone
import Quickshell
import Quickshell.Io
import QtQuick

// Phone: pairs a phone running the free KDE Connect app (Android or iPhone) on the same network, so its
// notifications arrive as WacOS banners; also rings it, sends files and shows its battery. Everything is
// off until switched on here. The work is done by /usr/bin/wacos-phone and KDE Connect.
ShellRoot {
	AppWindow {
		id: win
		title: "Phone"
		implicitWidth: 520
		implicitHeight: 520
		minimumSize: Qt.size(440, 400)

		property bool on: false
		property var devices: []
		property string computer: ""
		property string status: ""
		function refresh() { if (!query.running) query.running = true }
		function set(v) { on = v; status = ""; if (!v) devices = []; flip.command = ["wacos-phone", v ? "on" : "off"]; flip.running = true }
		function act(args, said) { cli.command = ["kdeconnect-cli"].concat(args); cli.startDetached(); status = said; later.restart() }
		Process { id: cli }
		Process { id: flip; onExited: later.restart() }
		Process {
			id: query
			command: ["wacos-phone", "status"]
			running: true
			stdout: StdioCollector { onStreamFinished: {
				let v; try { v = JSON.parse(text) } catch (e) { return }
				win.on = v.on; win.computer = v.name; win.devices = v.devices
			} }
		}
		Timer { id: later; interval: 1500; onTriggered: win.refresh() }
		Timer { interval: 6000; repeat: true; running: win.on; onTriggered: win.refresh() }

		Item {
			anchors.fill: parent
			Flickable {
				anchors { fill: parent; topMargin: 48; leftMargin: 24; rightMargin: 24; bottomMargin: 16 }
				contentHeight: col.implicitHeight
				clip: true
				Column {
					id: col
					width: parent.width
					spacing: 12
					Rectangle {
						width: parent.width; height: 66; radius: 22; color: win.card
						Column {
							x: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 3
							Text { text: "Phone Notifications"; color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.Bold } }
							Text { text: win.on ? "This computer is visible as “" + win.computer + "”" : "Off. Nothing is listening."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
						}
						UiSwitch { anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } on: win.on; onToggled: v => { win.set(v); on = Qt.binding(() => win.on) } }
					}
					Rectangle {
						width: parent.width; height: how.implicitHeight + 32; radius: 22; color: win.card
						visible: win.devices.length === 0
						Text {
							id: how
							x: 18; y: 16; width: parent.width - 36
							wrapMode: Text.WordWrap; lineHeight: 1.35
							color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 }
							text: "1. Install KDE Connect on your phone (free, Android and iPhone).\n2. Connect the phone to the same Wi-Fi as this computer.\n3. Switch on Phone Notifications here.\n4. Choose this computer in the phone app, or press Pair below when your phone appears.\n5. On the phone, allow KDE Connect to read notifications (Android). iPhone notifications do not come through this way; an iPhone shares files, ring and battery while the app is open."
						}
					}
					Text { visible: win.on && win.devices.length === 0; anchors.horizontalCenter: parent.horizontalCenter; text: "Looking for phones…"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
					Repeater {
						model: win.devices
						delegate: Rectangle {
							id: dev
							required property var modelData
							width: col.width; height: 106; radius: 22; color: win.card
							Ico { x: 18; y: 18; name: "phone"; size: 22; color: Theme.accent }
							Column {
								x: 52; y: 14; spacing: 3
								Text { text: dev.modelData.name; color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.Bold } }
								Text {
									color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 }
									text: (dev.modelData.paired ? (dev.modelData.reachable ? "Connected" : "Not nearby") : "Not paired") + (dev.modelData.battery !== null ? " · Battery " + dev.modelData.battery + "%" : "")
								}
							}
							Row {
								x: 18; anchors { bottom: parent.bottom; bottomMargin: 14 } spacing: 8
								UiButton { visible: !dev.modelData.paired; text: "Pair"; height: 30; fontSize: 12; onClicked: win.act(["-d", dev.modelData.id, "--pair"], "Accept the request on " + dev.modelData.name) }
								UiButton { visible: dev.modelData.paired && dev.modelData.reachable; text: "Ring"; icon: "bell"; height: 30; fontSize: 12; onClicked: win.act(["-d", dev.modelData.id, "--ring"], "Ringing " + dev.modelData.name) }
								UiButton { visible: dev.modelData.paired && dev.modelData.reachable; text: "Send File…"; icon: "share"; height: 30; fontSize: 12; onClicked: picker.open([], p => win.act(["-d", dev.modelData.id, "--share", p], "Sending " + p.split("/").pop())) }
								UiButton { visible: dev.modelData.paired; text: "Unpair"; height: 30; fontSize: 12; onClicked: win.act(["-d", dev.modelData.id, "--unpair"], "Unpaired " + dev.modelData.name) }
							}
						}
					}
					Text { width: parent.width; visible: win.status !== ""; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; text: win.status; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
				}
			}
			UiFilePanel { id: picker }
		}
	}
}
