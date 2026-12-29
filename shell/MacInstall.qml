import "lib/Paths.js" as Paths
import QtQuick
import Quickshell
import Quickshell.Io

// Installing a Mac app the Mac way: the opened disk image shows the app next to
// the Applications folder, and dragging the app onto the folder installs it.
LazyLoader {
	id: root
	active: Shell.macSource !== ""

	AppWindow {
		id: win
		title: win.info ? win.info.volume : "Opening…"
		implicitWidth: 560
		implicitHeight: 390
		minimumSize: Qt.size(560, 390)
		maximumSize: Qt.size(560, 390)
		head: 30
		quitOnClose: false
		onShut: Shell.macSource = ""

		property var info: null
		property string error: ""
		property string phase: "opening"   // opening, ready, installing, done, failed
		property var missing: []           // parts of macOS the app needs that WacOS lacks
		readonly property var app: info && info.apps.length > 0 ? info.apps[0] : null

		Process {
			id: opener
			running: true
			command: ["wacos-mac", "open", Shell.macSource]
			stdout: StdioCollector { id: openOut }
			stderr: StdioCollector { id: openErr }
			onExited: code => {
				try { win.info = JSON.parse(openOut.text) } catch (e) { win.info = null }
				if (code !== 0 || !win.info) { win.phase = "failed"; win.error = openErr.text.replace("wacos-mac: ", "").trim() || "This file could not be opened." }
				else if (win.info.apps.length === 0) { win.phase = "failed"; win.error = "There is no Mac app inside this file." }
				else win.phase = "ready"
			}
		}
		Process {
			id: installer
			stdout: StdioCollector { id: instOut }
			onExited: code => {
				try { win.missing = JSON.parse(instOut.text).missing || [] } catch (e) { win.missing = [] }
				if (code === 0) win.phase = "done"
				else { win.phase = "failed"; win.error = "The app could not be copied to Applications." }
			}
		}
		function install() {
			if (phase !== "ready") return
			phase = "installing"
			installer.command = ["wacos-mac", "install", app.path]
			installer.running = true
		}

		Text {
			anchors.centerIn: parent
			visible: win.phase === "opening" || win.phase === "failed"
			width: parent.width - 80
			horizontalAlignment: Text.AlignHCenter
			wrapMode: Text.Wrap
			text: win.phase === "opening" ? "Opening…" : win.error
			color: Theme.text2
			font { family: Theme.font; weight: Font.Medium; pixelSize: 14 }
		}

		Item {
			anchors.fill: parent
			visible: win.app !== null && win.phase !== "failed"

			// Applications folder: the drop target.
			Item {
				id: folder
				x: 360; y: 92; width: 128; height: 150
				readonly property bool lit: drop.containsDrag || win.phase === "installing" || win.phase === "done"
				Rectangle {
					anchors.horizontalCenter: parent.horizontalCenter
					width: 112; height: 112; radius: 26
					color: folder.lit ? Theme.accent : (Theme.dark ? "#33353d" : "#dfe3ea")
					Behavior on color { ColorAnimation { duration: Theme.fast } }
					Ico { anchors.centerIn: parent; name: win.phase === "done" ? "check" : "apps"; size: 56; stroke: 1.4; color: folder.lit ? "#ffffff" : Theme.text2 }
				}
				Text { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } text: "Applications"; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
				DropArea { id: drop; anchors.fill: parent; onDropped: win.install() }
			}

			Ico { x: 252; y: 126; name: "fwd"; size: 44; stroke: 1.4; color: Theme.text2; opacity: 0.7 }

			// The app: drag it onto the folder.
			Item {
				id: home
				x: 72; y: 92; width: 128; height: 150
				Item {
					id: token
					width: 128; height: 150
					Drag.active: dragger.drag.active
					Drag.hotSpot.x: 64; Drag.hotSpot.y: 56
					opacity: win.phase === "done" ? 0.35 : 1
					Image {
						id: pic
						anchors.horizontalCenter: parent.horizontalCenter
						width: 112; height: 112
						source: win.app && win.app.png ? Paths.url(win.app.png) : ""
						sourceSize: Qt.size(224, 224)
						visible: status === Image.Ready
					}
					Rectangle {
						visible: !pic.visible
						anchors.horizontalCenter: parent.horizontalCenter
						width: 112; height: 112; radius: 26; color: Theme.accent
						Ico { anchors.centerIn: parent; name: "mac"; size: 56; stroke: 1.4; color: "#ffffff" }
					}
					Text {
						anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
						width: 150; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideMiddle
						text: win.app ? win.app.name : ""
						color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold }
					}
					MouseArea {
						id: dragger
						anchors.fill: parent
						enabled: win.phase === "ready"
						drag.target: token
						onReleased: {
							if (token.Drag.target) token.Drag.drop()
							back.start()
						}
						onDoubleClicked: win.install()
					}
					ParallelAnimation {
						id: back
						NumberAnimation { target: token; property: "x"; to: 0; duration: Theme.normal; easing.type: Easing.OutCubic }
						NumberAnimation { target: token; property: "y"; to: 0; duration: Theme.normal; easing.type: Easing.OutCubic }
					}
				}
			}

			Text {
				anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 28 }
				text: win.phase === "done" ? win.app.name + " is installed"
					: win.phase === "installing" ? "Copying to Applications…"
					: "Drag " + (win.app ? win.app.name : "the app") + " to Applications"
				color: Theme.text
				font { family: Theme.font; pixelSize: 16; weight: Font.Bold }
			}
			Text {
				anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 58 }
				visible: win.app !== null && (win.app.runs !== "direct" || win.missing.length > 0)
				width: parent.width - 60; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
				text: win.missing.length > 0 ? "This app will probably not work yet. WacOS lacks " + win.missing.join(", ") + "."
					: win.app && win.app.runs === "translated" ? "Made for Apple silicon. It will run translated, which is slower." : "This app may not run on this computer."
				color: Theme.text2
				font { family: Theme.font; weight: Font.Medium; pixelSize: 12 }
			}
			Row {
				anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 18 }
				spacing: 10
				Repeater {
					model: win.phase === "done"
						? [{ label: "Open", primary: true, run: () => { Shell.run(["wacos-mac", "run", Quickshell.env("HOME") + "/Applications/" + win.app.path.split("/").pop()]); Shell.macSource = "" } }, { label: "Done", primary: false, run: () => { Shell.macSource = "" } }]
						: [{ label: "Install", primary: true, run: () => win.install() }]
					Rectangle {
						id: btn
						required property var modelData
						width: bl.implicitWidth + 34; height: 30; radius: 15
						color: modelData.primary ? Theme.accent : Theme.fill
						opacity: win.phase === "installing" ? 0.5 : 1
						Text { id: bl; anchors.centerIn: parent; text: btn.modelData.label; color: btn.modelData.primary ? Theme.accentText : Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
						MouseArea { anchors.fill: parent; onClicked: btn.modelData.run() }
					}
				}
			}
		}
	}
}
