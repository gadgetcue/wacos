import "../lib/Paths.js" as Paths
import Quickshell
import QtQuick
import ".."
import "../lib/Widgets.js" as W

// Calculator, Teleprompter, Shortcuts, Quick Actions, Quick Switches and Quick Look.
// Layouts follow MacDock (DesktopWidgetsDraw.cs, DeskMore.cs, DeskExpand.cs).
Family {
	id: fam
	tiles: ({ calculator: calc, prompter: prompter, shortcuts: shortcuts, actions: actions, switches: switches, quicklook: quicklook })
	views: ({ calculator: calcView, prompter: prompterView, quicklook: quicklookView })

	// A round tile button with an icon and a word under it.
	component Action: Item {
		id: ac
		property string icon: ""
		property string label: ""
		property color tint: W.blue
		property bool lit: true          // a switch that is off is grey
		property bool off: false         // cannot be used here
		signal clicked()
		opacity: off ? 0.4 : 1
		readonly property real knob: Math.min(width, height - 18, 54)
		Rectangle {
			id: knob
			x: (ac.width - width) / 2; y: 0; width: ac.knob; height: width; radius: width / 2
			color: ac.lit ? ac.tint : Qt.rgba(1, 1, 1, 0.14)
			scale: !WidgetStore.pressMotion ? 1 : area.pressed ? 0.92 : area.containsMouse ? 1.04 : 1
			Behavior on scale { enabled: WidgetStore.pressMotion; SpringAnimation { spring: 5; damping: 0.42; epsilon: 0.002 } }
			Behavior on color { ColorAnimation { duration: 160 } }
			Ico { anchors.centerIn: parent; name: ac.icon; size: parent.width * 0.46; color: "#ffffff" }
		}
		T { y: ac.knob + 3; width: ac.width; height: 15; px: 10.5; align: 1; color: WidgetStore.dim; text: ac.label }
		MouseArea { id: area; anchors.fill: parent; enabled: !ac.off; hoverEnabled: true; onClicked: ac.clicked() }
	}

	// ---------- Calculator: the sum is the widget's own text, so the tile and the large view share it ----------
	readonly property string sum: conf
	readonly property var answer: W.evaluate(sum)
	function shown() { return sum === "" ? "0" : sum }
	function press(k) {
		let s = sum
		if (k === "C") s = ""
		else if (k === "⌫") s = s.slice(0, -1)
		else if (k === "=") { if (answer !== null) s = answer === "0" ? "" : answer }
		else if (k === "±") { const a = answer; if (a !== null && a !== "0") s = a.charAt(0) === "-" ? a.slice(1) : "−" + a }
		else if ("+−×÷".indexOf(k) >= 0) { if (s === "" && k !== "−") return; s = "+−×÷".indexOf(s.slice(-1)) >= 0 ? s.slice(0, -1) + k : s + k }
		else if (s.length < 40) s += k
		save(s)
	}
	readonly property var keys4: ["7", "8", "9", "÷", "4", "5", "6", "×", "1", "2", "3", "−", "C", "0", "=", "+"]
	readonly property var keys5: ["C", "±", "%", "÷", "7", "8", "9", "×", "4", "5", "6", "−", "1", "2", "3", "+", "0", ".", "⌫", "="]
	component Key: Rectangle {
		id: key
		property string k: ""
		property real px: 15
		readonly property bool op: "+−×÷=".indexOf(k) >= 0
		readonly property bool soft: "C±%⌫".indexOf(k) >= 0
		radius: Math.min(width, height) / 2
		color: op ? W.orange : soft ? Qt.rgba(1, 1, 1, 0.3) : Qt.rgba(1, 1, 1, 0.13)
		scale: !WidgetStore.pressMotion ? 1 : ka.pressed ? 0.92 : 1
		Behavior on scale { enabled: WidgetStore.pressMotion; SpringAnimation { spring: 6; damping: 0.45; epsilon: 0.002 } }
		Rectangle { anchors.fill: parent; radius: parent.radius; color: "#ffffff"; opacity: ka.pressed ? 0.25 : ka.containsMouse ? 0.1 : 0 }
		T { anchors.fill: parent; px: key.px; bold: true; align: 1; text: key.k }
		MouseArea { id: ka; anchors.fill: parent; hoverEnabled: true; onClicked: fam.press(key.k) }
	}
	component Keypad: Grid {
		id: pad
		property var keys: fam.keys4
		property real cw: 30
		property real ch: 24
		property real px: 13
		columns: 4
		Repeater { model: pad.keys; Key { required property string modelData; width: pad.cw; height: pad.ch; k: modelData; px: pad.px } }
	}
	Component {
		id: calc
		Item {
			id: d
			// small: display over a 4x4 pad; medium: display left, pad right; large: display over a 5-row pad
			T { x: 14; y: fam.sz === 2 ? 22 : 10; width: (fam.sz === 1 ? 150 : d.width) - 28; height: 16; px: 11.5; align: 2; color: WidgetStore.dim
				text: fam.sum !== "" && fam.answer !== null && fam.answer !== fam.sum ? "= " + fam.answer : fam.sz === 1 && fam.sum === "" ? "Calculator" : "" }
			T { x: 14; y: fam.sz === 2 ? 40 : fam.sz === 1 ? 56 : 24; width: (fam.sz === 1 ? 150 : d.width) - 28; height: fam.sz === 0 ? 30 : 46; align: 2; elide: Text.ElideLeft
				px: (fam.sz === 0 ? 24 : 36) * (fam.shown().length > 9 ? 0.62 : 1); text: fam.shown() }
			Keypad { visible: fam.sz === 0; x: 12; y: 58; spacing: 5; cw: 31; ch: 20; px: 12 }
			Keypad { visible: fam.sz === 1; x: 172; y: 14; spacing: 6; cw: 35; ch: 29; px: 14 }
			Keypad { visible: fam.sz === 2; x: 16; y: 100; spacing: 8; cw: 72; ch: 40; px: 18; keys: fam.keys5 }
		}
	}
	Component {
		id: calcView
		Item {
			id: v
			focus: true
			Component.onCompleted: forceActiveFocus()
			Keys.onPressed: e => {
				const map = { "*": "×", "/": "÷", "-": "−", "x": "×" }
				if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) fam.press("=")
				else if (e.key === Qt.Key_Backspace) fam.press("⌫")
				else if (e.key === Qt.Key_Delete) fam.press("C")
				else if (e.text !== "" && "0123456789.+%()".indexOf(e.text) >= 0) fam.press(e.text)
				else if (map[e.text]) fam.press(map[e.text])
				else return
				e.accepted = true
			}
			T { x: 28; y: 34; width: v.width - 56; height: 22; px: 15; align: 2; color: WidgetStore.dim; text: fam.sum !== "" && fam.answer !== null && fam.answer !== fam.sum ? "= " + fam.answer : fam.sum !== "" && fam.answer === null ? "" : "" }
			T { x: 28; y: 60; width: v.width - 56; height: 76; align: 2; elide: Text.ElideLeft; px: 60 * (fam.shown().length > 12 ? 0.5 : fam.shown().length > 8 ? 0.72 : 1); text: fam.shown() }
			Keypad { x: 28; y: 160; spacing: 12; cw: 107; ch: 62; px: 24; keys: fam.keys5 }
			T { x: 28; y: v.height - 34; width: v.width - 56; height: 18; px: 12; align: 1; color: WidgetStore.dim; text: "Type on the keyboard, Return for the answer" }
		}
	}

	// ---------- Teleprompter: the script is the widget's own text ----------
	Component {
		id: prompter
		Item {
			id: d
			Head { text: "Teleprompter"; color: W.green }
			Ico { x: d.width - 34; y: 11; name: "play"; size: 16; color: W.green }
			Para { x: 16; y: 38; width: d.width - 32; height: d.height - 38 - 16; px: fam.sz === 2 ? 15 : 13; color: fam.conf.trim() === "" ? WidgetStore.dim : WidgetStore.ink; text: fam.conf.trim() === "" ? "Click to write your script, then read it as it scrolls" : fam.conf }
		}
	}
	Component {
		id: prompterView
		Item {
			id: v
			property bool reading: false
			property real pace: 40          // pixels a second
			Component.onCompleted: { pad.text = fam.conf; if (fam.conf.trim() === "") pad.take() }
			T { x: 24; y: 20; width: 220; height: 30; px: 22; bold: true; color: W.green; text: "Teleprompter" }
			Pill { visible: v.reading; x: v.width - 250; y: 22; width: 30; height: 28; text: "−"; onClicked: v.pace = Math.max(10, v.pace - 10) }
			T { visible: v.reading; x: v.width - 216; y: 22; width: 60; height: 28; px: 12; align: 1; color: WidgetStore.dim; text: "Speed " + Math.round(v.pace / 10) }
			Pill { visible: v.reading; x: v.width - 152; y: 22; width: 30; height: 28; text: "+"; onClicked: v.pace = Math.min(160, v.pace + 10) }
			Pill { x: v.width - 114; y: 22; width: 90; height: 28; px: 12.5; primary: !v.reading; text: v.reading ? "Edit" : "Read"; onClicked: { v.reading = !v.reading; reel.contentY = 0; roll.paused = false } }
			Rectangle { x: 20; y: 66; width: v.width - 40; height: v.height - 66 - 20; radius: 18; color: Qt.rgba(1, 1, 1, 0.07) }
			Pad { id: pad; visible: !v.reading; x: 36; y: 80; width: v.width - 72; height: v.height - 80 - 34; px: 16; hint: "Write or paste your script"; onTyped: t => fam.save(t) }
			Flickable {
				id: reel
				visible: v.reading
				x: 36; y: 80; width: v.width - 72; height: v.height - 80 - 34; clip: true
				contentWidth: width; contentHeight: script.height + height
				Text { id: script; y: reel.height * 0.4; width: reel.width; wrapMode: Text.Wrap; color: WidgetStore.ink; lineHeight: 1.25; font.family: Theme.font; font.pixelSize: 30; font.weight: Font.Bold; text: pad.text }
				MouseArea { anchors.fill: parent; onClicked: roll.paused = !roll.paused }
			}
			Timer { id: roll; property bool paused: false; interval: 16; repeat: true; running: v.reading && !paused
				onTriggered: { reel.contentY = Math.min(reel.contentHeight - reel.height, reel.contentY + v.pace * 0.016); if (reel.contentY >= reel.contentHeight - reel.height) paused = true } }
		}
	}

	// ---------- Shortcuts: the Dock's pinned apps ----------
	Component {
		id: shortcuts
		Item {
			id: d
			readonly property int cols: fam.sz === 0 ? 2 : 4
			readonly property int rows: fam.sz === 2 ? 4 : 2
			readonly property real cw: (d.width - 24) / cols
			readonly property real ch: (d.height - 24) / rows
			readonly property var apps: Prefs.pinned.map(id => Shell.entryFor(id)).filter(e => !!e).slice(0, cols * rows)
			Repeater {
				model: d.apps
				Item {
					id: app
					required property var modelData
					required property int index
					x: 12 + (index % d.cols) * d.cw; y: 12 + Math.floor(index / d.cols) * d.ch; width: d.cw; height: d.ch
					readonly property real side: Math.min(d.cw - 22, d.ch - 24, 52)
					Image {
						x: (parent.width - width) / 2; y: (parent.height - height - 16) / 2; width: app.side; height: app.side
						sourceSize: Qt.size(128, 128); smooth: true
						source: Quickshell.iconPath(app.modelData.icon, "application-x-executable")
						scale: !WidgetStore.pressMotion ? 1 : aa.pressed ? 0.9 : aa.containsMouse ? 1.06 : 1
						Behavior on scale { enabled: WidgetStore.pressMotion; SpringAnimation { spring: 5; damping: 0.42; epsilon: 0.002 } }
					}
					T { x: 2; y: (parent.height - app.side - 16) / 2 + app.side + 2; width: parent.width - 4; height: 15; px: 10.5; align: 1; color: WidgetStore.dim; text: app.modelData.name }
					MouseArea { id: aa; anchors.fill: parent; hoverEnabled: true; onClicked: app.modelData.execute() }
				}
			}
			Empty { visible: d.apps.length === 0; y: (d.height - 54) / 2; text: "Keep apps in the Dock to see them here" }
		}
	}

	// ---------- Quick Actions ----------
	readonly property var actionList: [
		{ icon: "notes", label: "New Note", tint: W.yellow, run: () => WidgetData.app("notes", "new") },
		{ icon: "camera", label: "Screenshot", tint: W.blue, run: () => Shell.run(["wacos-screenshot"]) },
		{ icon: "search", label: "Search", tint: W.indigo, run: () => Shell.toggle("spotlight") },
		{ icon: "timer", label: fam.timerOn ? "Pause Timer" : "Start Timer", tint: W.orange, run: () => Shell.timerToggle() },
		{ icon: "check", label: "Reminders", tint: W.red, run: () => WidgetData.app("reminders") },
		{ icon: "cal", label: "Calendar", tint: W.pink, run: () => WidgetData.app("calendar") },
		{ icon: "files", label: "Files", tint: W.teal, run: () => WidgetData.app("files") },
		{ icon: "settings", label: "Settings", tint: "#8e8e93", run: () => Shell.openSettings() }
	]
	readonly property bool timerOn: Shell.timerRunning
	Component {
		id: actions
		Item {
			id: d
			readonly property int cols: fam.sz === 0 ? 2 : 4
			readonly property int rows: fam.sz === 2 ? 2 : fam.sz === 0 ? 2 : 2
			readonly property real cw: (d.width - 24) / cols
			readonly property real ch: fam.sz === 2 ? 130 : (d.height - 24) / rows
			Head { visible: fam.sz === 2; text: "Quick Actions" }
			Repeater {
				model: fam.actionList.slice(0, d.cols * d.rows)
				Action {
					required property var modelData
					required property int index
					x: 12 + (index % d.cols) * d.cw + 4; y: (fam.sz === 2 ? 56 : 14) + Math.floor(index / d.cols) * d.ch; width: d.cw - 8; height: fam.sz === 2 ? 84 : d.ch - 6
					icon: modelData.icon; label: modelData.label; tint: modelData.tint
					onClicked: modelData.run()
				}
			}
		}
	}

	// ---------- Quick Switches ----------
	Component {
		id: switches
		Item {
			id: d
			readonly property var list: [
				{ icon: "wifi", label: WidgetData.wifiOn === null ? "No Wi-Fi" : "Wi-Fi", tint: W.blue, on: WidgetData.wifiOn === true, off: WidgetData.wifiOn === null, flip: () => WidgetData.setWifi(!WidgetData.wifiOn) },
				{ icon: "bt", label: WidgetData.btOn === null ? "No Bluetooth" : "Bluetooth", tint: W.blue, on: WidgetData.btOn === true, off: WidgetData.btOn === null, flip: () => WidgetData.setBt(!WidgetData.btOn) },
				{ icon: "moon", label: "Focus", tint: W.indigo, on: Shell.doNotDisturb, off: false, flip: () => Shell.doNotDisturb = !Shell.doNotDisturb },
				{ icon: "sun", label: Prefs.dark ? "Dark" : "Light", tint: W.orange, on: !Prefs.dark, off: false, flip: () => Prefs.dark = !Prefs.dark }
			]
			readonly property int cols: fam.sz === 0 ? 2 : fam.sz === 1 ? 4 : 2
			readonly property real cw: (d.width - 24) / cols
			readonly property real ch: fam.sz === 1 ? d.height - 24 : (d.height - 24) / 2
			Repeater {
				model: d.list
				Action {
					required property var modelData
					required property int index
					readonly property real want: fam.sz === 2 ? 110 : fam.sz === 1 ? 84 : 66
					x: 12 + (index % d.cols) * d.cw + (d.cw - width) / 2; y: 12 + Math.floor(index / d.cols) * d.ch + (d.ch - want) / 2; width: Math.min(d.cw - 8, want); height: want
					icon: modelData.icon; label: modelData.label; tint: modelData.tint; lit: modelData.on; off: modelData.off
					onClicked: modelData.flip()
				}
			}
		}
	}

	// ---------- Quick Look: recent files ----------
	function fileName(p) { return p.split("/").pop() }
	function fileKind(p) { const e = p.indexOf(".") >= 0 ? p.split(".").pop().toLowerCase() : ""; return /^(jpg|jpeg|png|webp|gif|svg|heic)$/.test(e) ? "image" : /^(mp3|flac|wav|ogg|m4a)$/.test(e) ? "music" : "doc" }
	component FileRow: Item {
		id: fr
		property string path: ""
		property real px: 12.5
		signal opened()
		height: 30
		Hit { anchors.fill: parent; radius: 8; onClicked: { WidgetData.open(fr.path); fr.opened() } }
		Rectangle { x: 4; y: (parent.height - 22) / 2; width: 22; height: 22; radius: 6; color: Qt.rgba(1, 1, 1, 0.12)
			Image { visible: fam.fileKind(fr.path) === "image"; anchors.fill: parent; source: fam.fileKind(fr.path) === "image" ? Paths.url(fr.path) : ""; sourceSize: Qt.size(64, 64); fillMode: Image.PreserveAspectCrop; asynchronous: true }
			Ico { visible: fam.fileKind(fr.path) !== "image"; anchors.centerIn: parent; name: fam.fileKind(fr.path); size: 13; color: WidgetStore.ink } }
		T { x: 34; width: parent.width - 40; height: parent.height; px: fr.px; text: fam.fileName(fr.path) }
	}
	Component {
		id: quicklook
		Item {
			id: d
			readonly property var list: WidgetData.recentFiles.slice(0, fam.sz === 2 ? 9 : 3)
			Head { text: "Quick Look" }
			Column {
				x: 10; y: 38; width: d.width - 20; spacing: fam.sz === 2 ? 2 : 6
				Repeater { model: d.list; FileRow { required property string modelData; width: d.width - 20; path: modelData } }
			}
			Empty { visible: d.list.length === 0; y: (d.height - 54) / 2 + 8; text: "Files you open will be listed here" }
		}
	}
	Component {
		id: quicklookView
		Item {
			id: v
			T { x: 24; y: 20; width: 300; height: 30; px: 22; bold: true; text: "Quick Look" }
			T { x: 24; y: 50; width: 400; height: 18; px: 13; color: WidgetStore.dim; text: "Files you opened lately" }
			ListView {
				x: 16; y: 84; width: v.width - 32; height: v.height - 84 - 16; clip: true; spacing: 2
				model: WidgetData.recentFiles
				delegate: FileRow { required property string modelData; width: ListView.view.width; height: 38; px: 14; path: modelData; onOpened: fam.close() }
			}
			Empty { visible: WidgetData.recentFiles.length === 0; y: 220; text: "Files you open will be listed here" }
		}
	}
}
