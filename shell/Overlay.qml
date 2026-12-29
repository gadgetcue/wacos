import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import "lib/SettingsPages.js" as Pages
import "lib/Sums.js" as Sums

// One full-screen layer that hosts whichever panel is open:
// menus, Applications, Spotlight or Control Centre. Clicking outside closes it.
PanelWindow {
	id: win
	// The panel on screen. It stays here while it fades out, after Shell.panel is already empty.
	property string cur: ""
	// 0 = closed, 1 = open. MacDock's timing: open 200 ms, close 120 ms (Launchpad 160 and 100).
	property real t: 0
	readonly property bool leaving: Shell.panel === ""
	// As MacDock: in from 0.96 with an ease-out, out to 0.97 at an even speed.
	readonly property real from: !Theme.menuAnim ? 1 : leaving ? 0.97 : 0.96
	readonly property real zoom: from + (1 - from) * t
	readonly property real slide: -Theme.popSlide * (1 - t)
	visible: cur !== ""
	Connections {
		target: Shell
		function onPanelChanged() {
			fade.stop()
			if (Shell.panel !== "") {
				if (win.cur !== Shell.panel) win.t = 0
				fade.easing.type = Easing.OutCubic
				win.cur = Shell.panel
				fade.to = 1; fade.duration = Shell.panel === "launchpad" ? Math.round(Theme.popOpen * 0.8) : Theme.popOpen
			} else {
				fade.easing.type = Easing.Linear
				fade.to = 0; fade.duration = win.cur === "launchpad" ? Math.round(Theme.popClose * 0.83) : Theme.popClose
			}
			fade.start()
		}
	}
	NumberAnimation { id: fade; target: win; property: "t"; easing.type: Easing.OutCubic; onFinished: if (win.t === 0) win.cur = "" }
	anchors { top: true; bottom: true; left: true; right: true }
	exclusionMode: ExclusionMode.Ignore
	color: "transparent"
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "wacos-overlay"
	WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
	// The compositor can leave parts of the first frames on screen (the sharp desktop showing through a panel,
	// or a faint copy of its edge). Drawing the whole layer again once the panel has settled clears them.
	Timer {
		id: settle
		property int left: 0
		interval: 400; repeat: true; running: left > 0
		onTriggered: { nudge.flip = !nudge.flip; left -= 1 }
	}
	onCurChanged: settle.left = cur === "" ? 0 : 3
	// No region once closing starts: the glass effect then fades the last shape out with the panel.
	BackgroundEffect.blurRegion: win.leaving ? null : win.cur === "cc" ? cc.blur : win.cur === "launchpad" ? padBlur : panelBlur

	Region { id: padBlur; item: pad; radius: 26 }
	Region {
		id: panelBlur
		item: win.cur === "spotlight" ? spot : win.cur === "menu" ? menu : win.cur === "notes" ? notes : win.cur === "stack" && fanStack.style === "grid" ? fanStack.gridPanel : null
		radius: win.cur === "menu" ? 12 : win.cur === "notes" || win.cur === "stack" ? 22 : 28
	}

	Rectangle { id: nudge; property bool flip: false; anchors.fill: parent; color: flip ? "#01000000" : "#00000000" }
	MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: Shell.close() }
	Shortcut { sequence: "Escape"; onActivated: if (!(win.cur === "launchpad" && pad.back())) Shell.close() }

	// A folder in the Dock, above the click-to-close area.
	DockStack { id: fanStack; visible: win.cur === "stack"; anchors.fill: parent; t: win.t; z: 1 }

	PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

	function matches(e, q) {
		q = q.toLowerCase()
		return Shell.appName(e).toLowerCase().includes(q) || e.name.toLowerCase().includes(q) || (e.genericName || "").toLowerCase().includes(q) || (e.keywords || []).some(k => k.toLowerCase().includes(q))
	}

	// ---------------- menu ----------------
	// One menu for the whole shell: menu bar menus drop from the bar, Dock menus rise from the Dock.
	// Items: { text, action, check, off (dimmed), head (small grey title) } or { separator: true }.
	Glass {
		id: menu
		readonly property bool up: !!(Shell.menu && Shell.menu.up)
		// From a Dock on the left or right the menu opens beside it, level with the icon.
		readonly property string side: up && Shell.menu && (Shell.menu.side === "left" || Shell.menu.side === "right") ? Shell.menu.side : ""
		property int blink: -1          // row that is flashing after a click
		visible: win.cur === "menu"
		strong: true
		radius: 12
		opacity: win.t; scale: win.zoom; transformOrigin: side === "left" ? Item.Left : side === "right" ? Item.Right : up ? Item.Bottom : Item.Top
		transform: Translate { y: menu.side ? 0 : menu.up ? -win.slide : win.slide } // not in y: the blur region stays at rest
		x: !Shell.menu ? 0 : side === "left" ? Theme.dockIcon + 34 : side === "right" ? win.width - Theme.dockIcon - 34 - width
			: Math.max(8, Math.min(up ? Shell.menu.x - width / 2 : Shell.menu.x, win.width - width - 8))
		y: side ? Math.max(Theme.barHeight + 2, Math.min(Shell.menu.x - height / 2, win.height - height - 8)) : up ? win.height - Theme.dockIcon - 34 - height : Theme.barHeight + 2
		width: 250
		height: menuCol.implicitHeight + 12
		MouseArea { anchors.fill: parent }
		// As on the Mac: the chosen row blinks once, then the menu goes away and the action runs.
		SequentialAnimation {
			id: blinker
			property var run: null
			property int row: -1
			ScriptAction { script: menu.blink = -2 }
			PauseAnimation { duration: Theme.motion ? 55 : 0 }
			ScriptAction { script: menu.blink = blinker.row }
			PauseAnimation { duration: Theme.motion ? 70 : 0 }
			ScriptAction { script: { menu.blink = -1; Shell.close(); if (blinker.run) blinker.run() } }
		}
		Column {
			id: menuCol
			anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
			Repeater {
				model: Shell.menu ? Shell.menu.items : []
				Item {
					id: mi
					required property var modelData
					required property int index
					readonly property bool plain: !modelData.separator && !modelData.head
					readonly property bool lit: plain && !modelData.off && (menu.blink === -1 ? mma.containsMouse : menu.blink === index)
					width: menuCol.width
					height: modelData.separator ? 11 : modelData.head ? 22 : 26
					Rectangle { visible: !!mi.modelData.separator; anchors.centerIn: parent; width: parent.width - 16; height: 1; color: Theme.line }
					Text {
						visible: !!mi.modelData.head
						anchors { verticalCenter: parent.verticalCenter; left: parent.left; leftMargin: 10 }
						text: mi.modelData.head || ""; color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.Bold }
					}
					Rectangle {
						visible: mi.plain
						anchors.fill: parent; radius: 7
						color: mi.lit ? Theme.accent : "transparent"
						Text {
							visible: !!mi.modelData.check
							anchors { verticalCenter: parent.verticalCenter; left: parent.left; leftMargin: 8 }
							text: "✓"; color: mi.lit ? Theme.accentText : Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Bold }
						}
						Text {
							anchors { verticalCenter: parent.verticalCenter; left: parent.left; leftMargin: 24; right: hint.left; rightMargin: 8 }
							text: mi.modelData.text || ""
							elide: Text.ElideMiddle
							color: mi.lit ? Theme.accentText : Theme.text
							opacity: mi.modelData.off ? 0.4 : 1
							font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
						}
						// the keys that do the same, as at the right of a Mac menu
						Text {
							id: hint
							anchors { verticalCenter: parent.verticalCenter; right: parent.right; rightMargin: 10 }
							text: mi.modelData.key || ""
							color: mi.lit ? Theme.accentText : Theme.text2
							opacity: mi.modelData.off ? 0.4 : 1
							font { family: Theme.font; weight: Font.Medium; pixelSize: 12 }
						}
						MouseArea {
							id: mma; anchors.fill: parent; hoverEnabled: true
							onClicked: { if (mi.modelData.off || blinker.running) return; blinker.row = mi.index; blinker.run = mi.modelData.action || null; blinker.restart() }
						}
					}
				}
			}
		}
	}

	// ---------------- Applications ----------------
	// MacDock's soft panel shadow: 30 px out, 8 px down, darkest alpha 52.
	GlassShadow { tile: pad; rings: 10; spread: 3; drop: 0.8; strength: 6 }
	Launchpad { id: pad; t: win.t; cur: win.cur; screenW: win.width; screenH: win.height }

	// ---------------- Spotlight ----------------
	Glass {
		id: spot
		visible: win.cur === "spotlight"
		anchors.horizontalCenter: parent.horizontalCenter
		y: Math.round(win.height * 0.22)
		transform: Translate { y: win.slide }
		opacity: win.t; scale: win.zoom; transformOrigin: Item.Top
		width: 640
		height: 56 + (results.count > 0 ? results.contentHeight + 14 : 0)
		radius: 28
		strong: true
		MouseArea { anchors.fill: parent }
		onVisibleChanged: if (visible) spotIn.text = ""
		function wants(key) { return Prefs.opt(key, true) !== false }
		// What Settings > Spotlight has switched on, in this order: { name, kind, icon, run }.
		readonly property var found: {
			const q = spotIn.text.trim(), out = []
			if (!q) return out
			const sum = wants("spot-calc") ? Sums.answer(q) : ""
			if (sum) out.push({ name: q + " = " + sum, kind: "Copy", icon: "accessories-calculator", run: () => { Shell.close(); Shell.run(["wl-copy", sum]) } })
			if (wants("spot-apps")) for (const e of Shell.apps.filter(e => win.matches(e, q) && !Shell.listHas("lp-hidden", e.id)).slice(0, 6)) out.push({ name: Shell.appName(e), kind: "Application", icon: e.icon, run: () => Shell.launch(e) })
			if (wants("spot-settings") && q.length > 2) for (const h of Pages.search(q).slice(0, 3)) out.push({ name: h.named ? h.name : h.rows[0].label, kind: h.named ? "Settings" : h.name, icon: "org.wacos.Settings", run: () => Shell.openSettings(h.page) })
			if (wants("spot-files")) for (const f of files) out.push({ name: f.split("/").pop(), kind: f.replace(Quickshell.env("HOME"), "~").replace(/\/[^/]*$/, ""), icon: "text-x-generic", run: () => { Shell.close(); Shell.run(["wacos-open", f]) } })
			if (wants("spot-web")) out.push({ name: "Search the web for “" + q + "”", kind: "Web", icon: "web-browser", run: () => { Shell.close(); Shell.run(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(q)]) } })
			return out.slice(0, 10)
		}
		property var files: []
		function look() {
			const q = spotIn.text.trim()
			finder.running = false
			if (q.length < 2 || !wants("spot-files")) { files = []; return }
			finder.command = ["sh", "-c", "timeout 3 find \"$HOME\" -maxdepth 7 -name '.*' -prune -o -iname \"*$1*\" -print 2>/dev/null | head -5", "sh", q.replace(/[\\*?\[\]]/g, "\\$&")]
			finder.running = true
		}
		Timer { id: typed; interval: 160; onTriggered: spot.look() }
		Process { id: finder; stdout: StdioCollector { onStreamFinished: spot.files = text.split("\n").filter(l => l) } }

		Ico { id: spIco; name: "search"; size: 22; color: Theme.text2; x: 20; y: 17 }
		TextInput {
			id: spotIn
			focus: Shell.panel == "spotlight"
			anchors { left: spIco.right; leftMargin: 12; right: parent.right; rightMargin: 20 }
			y: 14; height: 28
			color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 21 }
			clip: true
			Text { visible: !parent.text; text: "Spotlight Search"; color: Theme.text2; font: parent.font }
			onTextChanged: { results.currentIndex = 0; typed.restart() }
			Keys.onDownPressed: results.incrementCurrentIndex()
			Keys.onUpPressed: results.decrementCurrentIndex()
			Keys.onReturnPressed: if (results.currentItem) spot.found[results.currentIndex].run()
		}
		ListView {
			id: results
			anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 56; margins: 8 }
			height: contentHeight
			interactive: false
			model: spot.found
			delegate: Rectangle {
				id: r
				required property var modelData
				required property int index
				width: results.width; height: 44; radius: 12
				color: ListView.isCurrentItem ? Theme.accent : "transparent"
				AppIcon { x: 10; anchors.verticalCenter: parent.verticalCenter; size: 30; icon: r.modelData.icon }
				Text { x: 52; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 66 - kind.width - 12; elide: Text.ElideMiddle; text: r.modelData.name; color: r.ListView.isCurrentItem ? Theme.accentText : Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 15 } }
				Text { id: kind; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, 220); elide: Text.ElideMiddle; text: r.modelData.kind; color: r.ListView.isCurrentItem ? Theme.accentText : Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
				MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: results.currentIndex = r.index; onClicked: r.modelData.run() }
			}
		}
	}

	// ---------------- Notification Centre ----------------
	Glass {
		id: notes
		visible: win.cur === "notes"
		anchors { right: parent.right; rightMargin: 12; top: parent.top; topMargin: Theme.barHeight + 8 }
		transform: Translate { y: win.slide }
		opacity: win.t; scale: win.zoom; transformOrigin: Item.Top
		width: 340
		height: Math.min(win.height - 160, Math.max(110, notesList.contentHeight + 58))
		radius: 22
		strong: true
		MouseArea { anchors.fill: parent }
		Text { x: 18; y: 14; text: "Notification Centre"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.ExtraBold } }
		Rectangle {
			visible: Shell.notifications.length > 0
			anchors { right: parent.right; rightMargin: 14 } y: 11
			width: clearText.implicitWidth + 22; height: 24; radius: 12
			color: clearMa.containsMouse ? Theme.fillStrong : Theme.fill
			Text { id: clearText; anchors.centerIn: parent; text: "Clear All"; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
			MouseArea { id: clearMa; anchors.fill: parent; hoverEnabled: true; onClicked: { for (const n of Shell.notifications.slice()) n.dismiss() } }
		}
		Text { visible: Shell.notifications.length === 0; anchors.centerIn: parent; anchors.verticalCenterOffset: 14; text: "No Notifications"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
		ListView {
			id: notesList
			anchors { fill: parent; topMargin: 46; leftMargin: 10; rightMargin: 10; bottomMargin: 10 }
			clip: true; spacing: 6
			boundsBehavior: Flickable.StopAtBounds
			model: Shell.notifications.slice().reverse()
			delegate: Rectangle {
				id: note
				required property var modelData
				width: notesList.width; height: Math.max(52, noteBody.implicitHeight + 18); radius: 14
				color: noteMa.containsMouse ? Theme.fillStrong : Theme.fill
				AppIcon { id: noteIcon; x: 10; anchors.verticalCenter: parent.verticalCenter; size: 30; icon: note.modelData.appIcon || (Shell.entryFor(note.modelData.desktopEntry) || {}).icon || "preferences-desktop-notification" }
				Column {
					id: noteBody
					anchors { left: noteIcon.right; leftMargin: 9; right: parent.right; rightMargin: 30; verticalCenter: parent.verticalCenter }
					Text { width: parent.width; text: note.modelData.summary || note.modelData.appName; elide: Text.ElideRight; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.Bold } }
					Text { width: parent.width; visible: text.length > 0; text: note.modelData.body; textFormat: Text.PlainText; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
				}
				MouseArea { id: noteMa; anchors.fill: parent; hoverEnabled: true; onClicked: { const a = note.modelData.actions.find(x => x.identifier === "default"); if (a) a.invoke(); note.modelData.dismiss() } }
				Ico { visible: noteMa.containsMouse; anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter } name: "x"; size: 12; stroke: 2.2; color: Theme.text2 }
			}
		}
	}

	// ---------------- Control Centre ----------------
	// In its own file (ControlCentre.qml). Placed by x and y so that its blur regions know where it is.
	ControlCentre {
		id: cc
		visible: win.cur === "cc"
		x: win.width - width - 12
		y: Theme.barHeight + 8
		transform: Translate { y: win.slide }
		opacity: win.t; scale: win.zoom; transformOrigin: Item.TopRight
	}
}
