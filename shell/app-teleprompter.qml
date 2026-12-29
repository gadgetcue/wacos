//@ pragma UseQApplication
//@ pragma AppId org.wacos.Teleprompter
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

// Teleprompter: a black panel that grows out of the top centre of the screen, under the camera, with
// a scrolling script, a countdown, a speed in words a minute, text size, mirroring and its own editor.
// The script is kept in ~/.local/share/wacos/teleprompter.txt.
ShellRoot {
	id: app
	readonly property string dataDir: (Quickshell.env("XDG_DATA_HOME") || (Quickshell.env("HOME") + "/.local/share")) + "/wacos"
	FileView {
		id: script
		path: app.dataDir + "/teleprompter.txt"
		blockLoading: true
		printErrors: false
		watchChanges: true
		onFileChanged: reload()
		onLoaded: if (!win.editing && text() !== win.words) win.words = text()
	}
	AppStore { id: db; name: "teleprompter" }

	PanelWindow {
		id: win
		anchors.top: true
		exclusionMode: ExclusionMode.Ignore
		WlrLayershell.layer: WlrLayer.Overlay
		WlrLayershell.namespace: "wacos-teleprompter"
		WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
		implicitWidth: 620
		implicitHeight: 300
		color: "transparent"

		property string words: ""
		property real wpm: (db.extra || {}).wpm || 140
		property int size: (db.extra || {}).size || 30
		property bool mirror: !!(db.extra || {}).mirror
		property bool countdownOn: (db.extra || {}).countdown !== false
		property bool editing: false
		property bool playing: false
		property int count: 0               // seconds left before it starts
		property real at: 0                 // pixels scrolled
		property real open: 0
		readonly property int wordCount: words.trim() === "" ? 0 : words.trim().split(/\s+/).length
		readonly property real length: Math.max(0, label.implicitHeight - view.height / 2)
		readonly property real speed: wordCount > 0 ? label.implicitHeight / (wordCount / wpm * 60) : 0
		function keep() { db.extra = { wpm: wpm, size: size, mirror: mirror, countdown: countdownOn }; db.save() }
		function clock(s) { return Math.floor(s / 60) + ":" + String(Math.floor(s % 60)).padStart(2, "0") }
		function play() {
			if (editing || words.trim() === "") return
			if (playing || count > 0) { playing = false; count = 0; return }
			if (at >= length) at = 0
			if (countdownOn && at < 1) { count = 3; tick.restart() } else playing = true
		}
		function faster(d) { wpm = Math.max(40, Math.min(400, wpm + d)); keep() }
		function bigger(d) { size = Math.max(18, Math.min(72, size + d)); keep() }
		function edit() { playing = false; count = 0; editor.text = words; editing = true; editor.forceActiveFocus() }
		function done() { words = editor.text; script.setText(words); editing = false; at = 0; root.forceActiveFocus() }
		function quit() { if (editing) done(); playing = false; open = 0; bye.start() }
		Timer { id: bye; interval: 280; onTriggered: Qt.quit() }
		Timer { id: tick; interval: 1000; repeat: true; onTriggered: { win.count--; if (win.count <= 0) { stop(); win.playing = true } } running: false }
		FrameAnimation {
			running: win.playing
			onTriggered: { win.at = Math.min(win.length, win.at + win.speed * frameTime); if (win.at >= win.length) win.playing = false }
		}
		Behavior on open { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
		Component.onCompleted: { words = script.text(); open = 1; root.forceActiveFocus() }
		Process { id: mk; command: ["mkdir", "-p", app.dataDir]; running: true }

		Rectangle {
			id: panel
			// Grows from the size of the Island to the full panel.
			width: 190 + (win.width - 190) * win.open
			height: 34 + (win.height - 34) * win.open
			anchors.horizontalCenter: parent.horizontalCenter
			color: "#000000"
			radius: 26
			Rectangle { width: parent.width; height: Math.min(26, parent.height); color: "#000000" }
			clip: true

			Item {
				id: root
				anchors.fill: parent
				focus: true
				opacity: win.open > 0.85 ? 1 : 0
				Behavior on opacity { NumberAnimation { duration: Theme.fast } }
				Keys.onPressed: e => {
					if (win.editing) return
					if (e.key === Qt.Key_Space) win.play()
					else if (e.key === Qt.Key_Up) win.faster(10)
					else if (e.key === Qt.Key_Down) win.faster(-10)
					else if (e.key === Qt.Key_Plus || e.key === Qt.Key_Equal) win.bigger(3)
					else if (e.key === Qt.Key_Minus) win.bigger(-3)
					else if (e.key === Qt.Key_M) { win.mirror = !win.mirror; win.keep() }
					else if (e.key === Qt.Key_R) { win.at = 0; win.playing = false }
					else if (e.key === Qt.Key_E) win.edit()
					else if (e.key === Qt.Key_Escape) win.quit()
					else return
					e.accepted = true
				}

				// ---- Script ----
				Item {
					id: view
					anchors { fill: parent; leftMargin: 34; rightMargin: 34; topMargin: 12; bottomMargin: 52 }
					visible: !win.editing
					clip: true
					Text {
						id: label
						width: parent.width
						y: parent.height * 0.28 - win.at
						text: win.words.trim() === "" ? "Click to write your script" : win.words
						wrapMode: Text.WordWrap
						horizontalAlignment: Text.AlignHCenter
						color: win.words.trim() === "" ? "#8e8e93" : "#ffffff"
						font { family: Theme.font; pixelSize: win.words.trim() === "" ? 18 : win.size; weight: Font.Bold }
						transform: Scale { origin.x: label.width / 2; xScale: win.mirror ? -1 : 1 }
					}
					// Fade the text out at the top and bottom.
					Rectangle { width: parent.width; height: 28; gradient: Gradient { GradientStop { position: 0; color: "#000000" } GradientStop { position: 1; color: "transparent" } } }
					Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 40; gradient: Gradient { GradientStop { position: 0; color: "transparent" } GradientStop { position: 1; color: "#000000" } } }
					Text { anchors.centerIn: parent; visible: win.count > 0; text: win.count; color: "#ffffff"; style: Text.Outline; styleColor: "#000000"; font { family: Theme.font; pixelSize: 90; weight: Font.ExtraBold } }
					MouseArea {
						anchors.fill: parent
						onClicked: { root.forceActiveFocus(); if (win.words.trim() === "") win.edit(); else win.play() }
						onWheel: w => win.at = Math.max(0, Math.min(win.length, win.at - w.angleDelta.y * 0.5))
					}
				}
				// ---- Editor ----
				Rectangle {
					anchors { fill: parent; leftMargin: 14; rightMargin: 14; topMargin: 14; bottomMargin: 52 }
					radius: 18; color: "#1c1c1e"; visible: win.editing
					Flickable {
						id: fl
						anchors { fill: parent; margins: 14 } clip: true; contentHeight: editor.implicitHeight; boundsBehavior: Flickable.StopAtBounds
						interactive: false
						WheelHandler { onWheel: w => fl.contentY = Math.max(0, Math.min(Math.max(0, fl.contentHeight - fl.height), fl.contentY - w.angleDelta.y * 0.5)) }
						TextEdit {
							id: editor
							width: fl.width; height: Math.max(fl.height, implicitHeight)
							color: "#ffffff"; selectionColor: Theme.accent; selectByMouse: true; wrapMode: TextEdit.Wrap
							font { family: Theme.font; weight: Font.Medium; pixelSize: 15 }
							onCursorRectangleChanged: { const r = cursorRectangle; if (r.y < fl.contentY) fl.contentY = r.y; else if (r.y + r.height > fl.contentY + fl.height) fl.contentY = r.y + r.height - fl.height }
							Keys.onEscapePressed: win.done()
						}
					}
				}

				// ---- Controls ----
				Item {
					anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 14; rightMargin: 14; bottomMargin: 10 }
					height: 32
					component Btn: Rectangle {
						id: b
						property string icon: ""
						property string label: ""
						property bool on: false
						signal hit()
						height: 32; width: label !== "" ? t.implicitWidth + 24 : 32; radius: 16
						color: on ? "#3a3a3c" : bm.containsMouse ? "#2c2c2e" : "transparent"
						Ico { anchors.centerIn: parent; visible: b.label === ""; name: b.icon; size: 16; color: "#ffffff"; filled: b.icon === "playfill" || b.icon === "pausefill" }
						Text { id: t; anchors.centerIn: parent; text: b.label; color: "#ffffff"; font { family: Theme.font; pixelSize: 12; weight: Font.Bold } }
						MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; onClicked: b.hit() }
					}
					Row {
						anchors.left: parent.left; spacing: 4
						visible: !win.editing
						Btn { icon: win.playing || win.count > 0 ? "pausefill" : "playfill"; onHit: win.play() }
						Btn { icon: "restart"; onHit: { win.at = 0; win.playing = false } }
						Btn { icon: "minus"; onHit: win.faster(-10) }
						Text { anchors.verticalCenter: parent.verticalCenter; text: Math.round(win.wpm) + " wpm"; color: "#ffffff"; font { family: Theme.font; weight: Font.Medium; pixelSize: 12; features: { "tnum": 1 } } }
						Btn { icon: "plus"; onHit: win.faster(10) }
						Btn { label: "A−"; onHit: win.bigger(-3) }
						Btn { label: "A+"; onHit: win.bigger(3) }
						Btn { icon: "mirror"; on: win.mirror; onHit: { win.mirror = !win.mirror; win.keep() } }
						Btn { label: "3s"; on: win.countdownOn; onHit: { win.countdownOn = !win.countdownOn; win.keep() } }
					}
					Row {
						anchors.right: parent.right; spacing: 4
						Text { anchors.verticalCenter: parent.verticalCenter; visible: !win.editing && win.wordCount > 0; text: win.clock(win.speed > 0 ? Math.max(0, (win.length - win.at) / win.speed) : 0); color: "#8e8e93"; rightPadding: 4; font { family: Theme.font; weight: Font.Medium; pixelSize: 12; features: { "tnum": 1 } } }
						Btn { visible: !win.editing; icon: "pen"; onHit: win.edit() }
						Btn { visible: !win.editing; icon: "folder"; onHit: files.open(["txt", "md"], p => { opener.path = p; opener.reload() }) }
						Btn { visible: win.editing; label: "Done"; on: true; onHit: win.done() }
						Btn { icon: "x"; onHit: win.quit() }
					}
				}
				FileView { id: opener; blockLoading: false; printErrors: false; onLoaded: { win.words = text(); script.setText(win.words); win.at = 0; win.playing = false } }
			}
		}
		UiFilePanel { id: files }
	}
}
