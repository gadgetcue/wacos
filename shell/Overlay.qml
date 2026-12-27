import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Networking
import Quickshell.Bluetooth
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
	readonly property real zoom: Theme.popScale + (1 - Theme.popScale) * t
	readonly property real slide: -Theme.popSlide * (1 - t)
	visible: cur !== ""
	Connections {
		target: Shell
		function onPanelChanged() {
			fade.stop()
			if (Shell.panel !== "") {
				if (win.cur !== Shell.panel) win.t = 0
				win.cur = Shell.panel
				fade.to = 1; fade.duration = Shell.panel === "launchpad" ? Math.round(Theme.popOpen * 0.8) : Theme.popOpen
			} else {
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
	BackgroundEffect.blurRegion: win.cur === "cc" ? ccBlur : win.cur === "launchpad" ? padBlur : panelBlur
	Region { id: padBlur; item: pad; radius: 22 }
	Region {
		id: panelBlur
		item: win.cur === "spotlight" ? spot : win.cur === "menu" ? menu : win.cur === "notes" ? notes : null
		radius: win.cur === "menu" ? 12 : win.cur === "notes" ? 22 : 28
	}
	Region {
		id: ccBlur
		regions: [
			Region { item: tWifi; radius: 29 }, Region { item: tBt; radius: 29 }, Region { item: tFiles; radius: 29 }, Region { item: tNight; radius: 29 }, Region { item: tShot; radius: 29 }, Region { item: tFocus; radius: 29 }, Region { item: tDisp; radius: 29 }, Region { item: tDark; radius: 29 }, Region { item: tTimer; radius: 29 }, Region { item: tLock; radius: 29 },
			Region { item: tPlay; radius: 30 },
			Region { item: bright; radius: 29 }, Region { item: sound; radius: 29 }, Region { item: tEdit; radius: 15 }
		]
	}

	MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: Shell.close() }
	Shortcut { sequence: "Escape"; onActivated: Shell.close() }

	PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

	function matches(e, q) {
		q = q.toLowerCase()
		return e.name.toLowerCase().includes(q) || (e.genericName || "").toLowerCase().includes(q) || (e.keywords || []).some(k => k.toLowerCase().includes(q))
	}

	// ---------------- menu ----------------
	// One menu for the whole shell: menu bar menus drop from the bar, Dock menus rise from the Dock.
	// Items: { text, action, check, off (dimmed), head (small grey title) } or { separator: true }.
	Glass {
		id: menu
		readonly property bool up: !!(Shell.menu && Shell.menu.up)
		property int blink: -1          // row that is flashing after a click
		visible: win.cur === "menu"
		strong: true
		radius: 12
		opacity: win.t; scale: win.zoom; transformOrigin: up ? Item.Bottom : Item.TopLeft
		x: Shell.menu ? Math.max(8, Math.min(up ? Shell.menu.x - width / 2 : Shell.menu.x, win.width - width - 8)) : 0
		y: up ? win.height - Theme.dockIcon - 34 - height - win.slide : Theme.barHeight + 2 + win.slide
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
						text: mi.modelData.head || ""; color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold }
					}
					Rectangle {
						visible: mi.plain
						anchors.fill: parent; radius: 7
						color: mi.lit ? Theme.accent : "transparent"
						Text {
							visible: !!mi.modelData.check
							anchors { verticalCenter: parent.verticalCenter; left: parent.left; leftMargin: 8 }
							text: "✓"; color: mi.lit ? Theme.accentText : Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold }
						}
						Text {
							anchors { verticalCenter: parent.verticalCenter; left: parent.left; leftMargin: 24; right: hint.left; rightMargin: 8 }
							text: mi.modelData.text || ""
							elide: Text.ElideMiddle
							color: mi.lit ? Theme.accentText : Theme.text
							opacity: mi.modelData.off ? 0.4 : 1
							font { family: Theme.font; pixelSize: 13 }
						}
						// the keys that do the same, as at the right of a Mac menu
						Text {
							id: hint
							anchors { verticalCenter: parent.verticalCenter; right: parent.right; rightMargin: 10 }
							text: mi.modelData.key || ""
							color: mi.lit ? Theme.accentText : Theme.text2
							opacity: mi.modelData.off ? 0.4 : 1
							font { family: Theme.font; pixelSize: 12 }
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
	Glass {
		id: pad
		visible: win.cur === "launchpad"
		anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: -10 }
		width: Math.min(760, win.width - 120)
		height: Math.min(520, win.height - 220)
		radius: 22
		// As in MacDock: slides up a little while it fades in, and drops out quicker.
		opacity: win.t
		transform: Translate { y: Theme.menuAnim ? 26 * (1 - win.t) : 0 }
		MouseArea { anchors.fill: parent }
		onVisibleChanged: if (visible) { padSearch.text = ""; pad.category = "All" }

		property string category: "All"
		readonly property int iconSize: Prefs.opt("lp-size", 64)
		readonly property bool hoverLift: Theme.motion && Prefs.opt("lp-hover", true) !== false
		readonly property var categories: ({
			"All": null,
			"Productivity": ["Office", "TextEditor", "Calendar", "Finance"],
			"Internet": ["Network", "WebBrowser", "Email", "Chat"],
			"Creativity": ["Graphics", "AudioVideo", "Audio", "Video", "Photography"],
			"Games": ["Game"],
			"Developer": ["Development", "IDE"],
			"Utilities": ["Utility", "System", "Settings", "FileManager", "TerminalEmulator", "Archiving"]
		})
		readonly property var shown: Shell.apps.filter(e => {
			if (padSearch.text && !win.matches(e, padSearch.text)) return false
			const want = categories[category]
			if (!want) return true
			return (e.categories || []).some(c => want.includes(c))
		})

		ColumnLayout {
			anchors { fill: parent; leftMargin: 16; rightMargin: 10; topMargin: 12; bottomMargin: 12 }
			spacing: 10
			// One panel, as in MacDock: the header is a type-to-search field named "Applications".
			RowLayout {
				Layout.fillWidth: true; Layout.rightMargin: 6
				spacing: 10
				Ico { name: "apps"; size: 20; color: Theme.text }
				TextInput {
					id: padSearch
					Layout.fillWidth: true
					focus: Shell.panel == "launchpad"
					color: Theme.text; font { family: Theme.font; pixelSize: 20; weight: Font.Medium }
					clip: true
					Keys.onReturnPressed: if (pad.shown.length > 0) Shell.launch(pad.shown[0])
					Text { visible: !parent.text; text: "Applications"; color: Theme.text; opacity: 0.8; font: parent.font }
				}
				Item {
					Layout.preferredWidth: 30; Layout.preferredHeight: 26
					Rectangle { anchors.fill: parent; radius: 8; color: moreMa.containsMouse ? Theme.fill : "transparent" }
					Row { anchors.centerIn: parent; spacing: 3; Repeater { model: 3; Rectangle { width: 3.5; height: 3.5; radius: 2; color: Theme.text } } }
					MouseArea { id: moreMa; anchors.fill: parent; hoverEnabled: true; onClicked: Shell.openSettings("dock") }
				}
			}
			Rectangle { Layout.fillWidth: true; Layout.rightMargin: 6; Layout.preferredHeight: 1; color: Qt.rgba(1, 1, 1, Theme.dark ? 0.10 : 0); border.width: 0; Rectangle { anchors.fill: parent; visible: !Theme.dark; color: Qt.rgba(0, 0, 0, 0.10) } }
			Row {
				spacing: 6
				Repeater {
					model: Object.keys(pad.categories)
					Rectangle {
						id: pill
						required property string modelData
						readonly property bool on: pad.category === modelData
						width: pt.implicitWidth + 18; height: 24; radius: 7
						color: on ? Theme.fillStrong : (pma.containsMouse ? Theme.fillStrong : Theme.fill)
						border { width: on ? 1 : 0; color: Qt.rgba(1, 1, 1, 0.25) }
						Text { id: pt; anchors.centerIn: parent; text: pill.modelData === "All" ? "All Apps" : pill.modelData; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Medium } }
						MouseArea { id: pma; anchors.fill: parent; hoverEnabled: true; onClicked: pad.category = pill.modelData }
					}
				}
			}
			GridView {
				id: grid
				Layout.fillWidth: true; Layout.fillHeight: true
				clip: true
				cellWidth: Math.floor((width - 8) / (pad.iconSize > 70 ? 6 : pad.iconSize < 60 ? 8 : 7)); cellHeight: pad.iconSize + 36
				ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 6 }
				model: pad.shown
				boundsBehavior: Flickable.StopAtBounds
				delegate: Item {
					id: cell
					required property var modelData
					required property int index
					width: grid.cellWidth; height: grid.cellHeight
					Rectangle { anchors { fill: parent; margins: 4 } radius: 12; color: cma.containsMouse && !pad.hoverLift ? Theme.fill : "transparent" }
					Rectangle { visible: cell.index >= Math.round(grid.width / grid.cellWidth); width: parent.width; height: 1; color: Theme.dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0, 0, 0, 0.07) }
					Column {
						anchors.centerIn: parent
						spacing: 6
						AppIcon {
							anchors.horizontalCenter: parent.horizontalCenter; size: pad.iconSize - 16; icon: cell.modelData.icon
							// Hover lift, as in MacDock; pressed dips.
							scale: cma.pressed ? 0.92 : (cma.containsMouse && pad.hoverLift ? 1.12 : 1)
							Behavior on scale { NumberAnimation { duration: cma.pressed ? 90 : 220; easing.type: Easing.OutCubic } }
						}
						Text {
							width: cell.width - 16; horizontalAlignment: Text.AlignHCenter
							text: cell.modelData.name; elide: Text.ElideRight
							color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Medium }
						}
					}
					MouseArea { id: cma; anchors.fill: parent; hoverEnabled: true; onClicked: Shell.launch(cell.modelData) }
				}
			}
			Text {
				visible: pad.shown.length === 0
				Layout.alignment: Qt.AlignHCenter
				text: "No apps found"; color: Theme.text2; font { family: Theme.font; pixelSize: 14 }
			}
		}
	}

	// ---------------- Spotlight ----------------
	Glass {
		id: spot
		visible: win.cur === "spotlight"
		anchors.horizontalCenter: parent.horizontalCenter
		y: Math.round(win.height * 0.22) + win.slide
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
			if (wants("spot-apps")) for (const e of Shell.apps.filter(e => win.matches(e, q)).slice(0, 6)) out.push({ name: e.name, kind: "Application", icon: e.icon, run: () => Shell.launch(e) })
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
			color: Theme.text; font { family: Theme.font; pixelSize: 21 }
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
				Text { x: 52; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 66 - kind.width - 12; elide: Text.ElideMiddle; text: r.modelData.name; color: r.ListView.isCurrentItem ? Theme.accentText : Theme.text; font { family: Theme.font; pixelSize: 15 } }
				Text { id: kind; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, 220); elide: Text.ElideMiddle; text: r.modelData.kind; color: r.ListView.isCurrentItem ? Theme.accentText : Theme.text2; font { family: Theme.font; pixelSize: 12 } }
				MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: results.currentIndex = r.index; onClicked: r.modelData.run() }
			}
		}
	}

	// ---------------- Notification Centre ----------------
	Glass {
		id: notes
		visible: win.cur === "notes"
		anchors { right: parent.right; rightMargin: 12; top: parent.top; topMargin: Theme.barHeight + 8 + win.slide }
		opacity: win.t; scale: win.zoom; transformOrigin: Item.TopRight
		width: 340
		height: Math.min(win.height - 160, Math.max(110, notesList.contentHeight + 58))
		radius: 22
		strong: true
		MouseArea { anchors.fill: parent }
		Text { x: 18; y: 14; text: "Notification Centre"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.Bold } }
		Rectangle {
			visible: Shell.notifications.length > 0
			anchors { right: parent.right; rightMargin: 14 } y: 11
			width: clearText.implicitWidth + 22; height: 24; radius: 12
			color: clearMa.containsMouse ? Theme.fillStrong : Theme.fill
			Text { id: clearText; anchors.centerIn: parent; text: "Clear All"; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Medium } }
			MouseArea { id: clearMa; anchors.fill: parent; hoverEnabled: true; onClicked: { for (const n of Shell.notifications.slice()) n.dismiss() } }
		}
		Text { visible: Shell.notifications.length === 0; anchors.centerIn: parent; anchors.verticalCenterOffset: 14; text: "No Notifications"; color: Theme.text2; font { family: Theme.font; pixelSize: 13 } }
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
					Text { width: parent.width; text: note.modelData.summary || note.modelData.appName; elide: Text.ElideRight; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
					Text { width: parent.width; visible: text.length > 0; text: note.modelData.body; textFormat: Text.PlainText; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
				}
				MouseArea { id: noteMa; anchors.fill: parent; hoverEnabled: true; onClicked: { const a = note.modelData.actions.find(x => x.identifier === "default"); if (a) a.invoke(); note.modelData.dismiss() } }
				Ico { visible: noteMa.containsMouse; anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter } name: "x"; size: 12; stroke: 2.2; color: Theme.text2 }
			}
		}
	}

	// ---------------- Control Centre ----------------
	// Separate glass capsules, as in MacDock: toggles on the left, Now Playing and
	// round buttons on the right, thin sliders below.
	Item {
		id: cc
		visible: win.cur === "cc"
		anchors { right: parent.right; rightMargin: 12; top: parent.top; topMargin: Theme.barHeight + 8 + win.slide }
		opacity: win.t; scale: win.zoom; transformOrigin: Item.TopRight
		width: 310
		height: ccCol.implicitHeight
		readonly property var sink: Pipewire.defaultAudioSink
		readonly property var bt: Bluetooth.defaultAdapter
		readonly property bool hasWifi: Networking.devices.values.some(d => d.type === DeviceType.Wifi)
		readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
		readonly property int unit: 58      // height of one capsule
		readonly property int gap: 10

		// Clear Liquid Glass, as in MacDock: the blurred, bent backdrop shows through a light tint.
		component Capsule: Glass {
			color: Theme.dark ? Qt.rgba(0.08, 0.09, 0.11, 0.26) : Qt.rgba(1, 1, 1, 0.34)
			radius: height / 2
			MouseArea { anchors.fill: parent }
		}
		// A capsule with a round badge and two lines of text.
		component Toggle: Capsule {
			id: tg
			property string icon
			property string title
			property string sub: ""
			property bool on
			property color tint: "#0a84ff"
			property bool more: false
			signal toggled()
			implicitHeight: cc.unit
			scale: tma.pressed ? 0.97 : 1
			Behavior on scale { NumberAnimation { duration: tma.pressed ? 90 : 260; easing.type: Easing.OutCubic } }
			// The badge's icon plays a short pulse when the toggle is clicked (550 ms in MacDock).
			SequentialAnimation {
				id: pulse
				NumberAnimation { target: badgeIco; property: "scale"; to: 1.28; duration: Theme.motion ? 180 : 0; easing.type: Easing.OutCubic }
				NumberAnimation { target: badgeIco; property: "scale"; to: 1; duration: Theme.motion ? 370 : 0; easing.type: Easing.OutCubic }
			}
			onToggled: if (Prefs.opt("cc-icon-anim", true) !== false) pulse.restart()
			Rectangle {
				id: badge
				x: 11; anchors.verticalCenter: parent.verticalCenter
				width: 36; height: 36; radius: 18
				color: tg.on ? tg.tint : Qt.rgba(1, 1, 1, 0.24)
				Ico { id: badgeIco; anchors.centerIn: parent; name: tg.icon; size: 18; color: "#ffffff"; stroke: 1.9 }
				Behavior on color { ColorAnimation { duration: Theme.normal } }
			}
			Column {
				anchors { left: badge.right; leftMargin: 9; right: parent.right; rightMargin: tg.more ? 22 : 10; verticalCenter: parent.verticalCenter }
				spacing: 1
				Text { width: parent.width; elide: Text.ElideRight; text: tg.title; color: "#ffffff"; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
				Text { visible: tg.sub.length > 0; text: tg.sub; color: "#ffffff"; opacity: 0.62; font { family: Theme.font; pixelSize: 11 }
					elide: Text.ElideRight; width: parent.width }
			}
			Ico { visible: tg.more; anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter } name: "chevron"; size: 12; color: "#ffffff"; opacity: 0.7 }
			MouseArea { id: tma; anchors.fill: parent; onClicked: tg.toggled() }
		}
		// A capsule with a title and a thin line slider.
		component Slide: Capsule {
			id: sl
			property string title
			property string icon
			property string iconEnd
			property real value
			signal moved(real v)
			implicitHeight: cc.unit
			Text { x: 16; y: 8; text: sl.title; color: "#ffffff"; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
			Ico { x: 14; y: 33; name: sl.icon; size: 12; color: "#ffffff" }
			Ico { anchors { right: parent.right; rightMargin: 14 } y: 30; name: sl.iconEnd; size: 17; color: "#ffffff" }
			Item {
				id: track
				x: 34; y: 29; width: parent.width - 74; height: 20
				Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 3; radius: 1.5; color: Qt.rgba(1, 1, 1, 0.28) }
				Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * sl.value; height: 3; radius: 1.5; color: "#ffffff" }
				MouseArea {
					anchors { fill: parent; margins: -6 }
					function set(e) { sl.moved(Math.max(0, Math.min(1, (e.x - 6) / track.width))) }
					onPressed: e => set(e)
					onPositionChanged: e => set(e)
				}
			}
		}

		Column {
			id: ccCol
			width: parent.width
			spacing: cc.gap
			Row {
				spacing: cc.gap
				// Left column, as in MacDock: Now Playing on top.
				Column {
					id: leftCol
					width: (cc.width - cc.gap) / 2
					spacing: cc.gap
					Capsule {
						id: tPlay
						width: parent.width; height: cc.unit * 2 + cc.gap
						radius: 30
						Rectangle {
							id: art
							x: 14; y: 14; width: 34; height: 34; radius: 8
							color: Qt.rgba(1, 1, 1, 0.24)
							clip: true
							Image { anchors.fill: parent; source: cc.player && cc.player.trackArtUrl ? cc.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
						}
						Column {
							anchors { left: art.right; leftMargin: 9; right: parent.right; rightMargin: 12; verticalCenter: art.verticalCenter }
							Text { width: parent.width; elide: Text.ElideRight; text: cc.player && cc.player.trackTitle ? cc.player.trackTitle : "Not Playing"; color: "#ffffff"; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
							Text { width: parent.width; elide: Text.ElideRight; visible: text.length > 0; text: cc.player && cc.player.trackArtist ? cc.player.trackArtist : ""; color: "#ffffff"; opacity: 0.62; font { family: Theme.font; pixelSize: 11 } }
						}
						Row {
							anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 16 }
							spacing: 20
							Repeater {
								model: [["rew", () => { if (cc.player) cc.player.previous() }],
									[cc.player && cc.player.isPlaying ? "pausefill" : "playfill", () => { if (cc.player) cc.player.togglePlaying() }],
									["ffwd", () => { if (cc.player) cc.player.next() }]]
								Item {
									id: pb
									required property var modelData
									width: 24; height: 24
									Ico { anchors.centerIn: parent; name: pb.modelData[0]; size: 22; color: "#ffffff"; stroke: 0.1; filled: true }
									MouseArea { anchors.fill: parent; onClicked: pb.modelData[1]() }
								}
							}
						}
					}
					Toggle {
						id: tFiles; width: parent.width
						icon: "airdrop"; title: "Files"
						onToggled: { Shell.close(); Shell.run(["wacos-app", "files"]) }
					}
					Toggle {
						id: tNight; width: parent.width
						icon: "sun"; title: "Night Light"; tint: "#ff9f0a"
						on: Prefs.nightLight; sub: Prefs.nightLight ? "On" : "Off"
						onToggled: Prefs.nightLight = !Prefs.nightLight
					}
					Toggle {
						id: tShot; width: parent.width
						icon: "image"; title: "Screenshot"; sub: "Capture screen"
						onToggled: { Shell.close(); Shell.run(["wacos-screenshot"]) }
					}
					Toggle {
						id: tDark; width: parent.width
						icon: "moon"; title: "Dark Mode"
						on: Theme.dark; sub: Theme.dark ? "On" : "Off"
						onToggled: Prefs.dark = !Prefs.dark
					}
				}
				// Right column: connections first.
				Column {
					width: (cc.width - cc.gap) / 2
					spacing: cc.gap
					Toggle {
						id: tWifi; width: parent.width; more: true
						icon: cc.hasWifi ? "wifi" : "ethernet"; title: cc.hasWifi ? "Wi-Fi" : "Network"
						on: cc.hasWifi ? Networking.wifiEnabled : Networking.devices.values.some(d => d.connected)
						sub: cc.hasWifi ? (Networking.wifiEnabled ? "On" : "Off") : (on ? "Connected" : "Not connected")
						onToggled: { if (cc.hasWifi) Networking.wifiEnabled = !Networking.wifiEnabled; else Shell.openSettings("network") }
					}
					Toggle {
						id: tBt; width: parent.width; more: true
						icon: "bt"; title: "Bluetooth"
						on: cc.bt ? cc.bt.enabled : false
						sub: cc.bt ? (cc.bt.enabled ? "On" : "Off") : "No adapter"
						onToggled: { if (cc.bt) cc.bt.enabled = !cc.bt.enabled; else Shell.openSettings("bluetooth") }
					}
					Toggle {
						id: tFocus; width: parent.width
						icon: "moon"; title: "Focus"
						on: Shell.doNotDisturb; sub: Shell.doNotDisturb ? "On" : "Off"; tint: "#5e5ce6"
						onToggled: Shell.doNotDisturb = !Shell.doNotDisturb
					}
					Toggle {
						id: tDisp; width: parent.width
						icon: "display"; title: "Displays"
						onToggled: Shell.openSettings("displays")
					}
					Toggle {
						id: tTimer; width: parent.width
						icon: "clock"; title: "Timer"; tint: "#ff9f0a"
						on: Shell.timerRunning
						sub: Shell.timerRunning ? Shell.timerText : "Start"
						onToggled: Shell.timerToggle()
					}
					Toggle {
						id: tLock; width: parent.width
						icon: "lock"; title: "Lock Screen"
						onToggled: { Shell.close(); Shell.locked = true }
					}
				}
			}
			Slide {
				id: bright
				width: parent.width
				title: "Display"; icon: "sun"; iconEnd: "sun"
				value: 1
				onMoved: v => { bright.value = v; Shell.run(["brightnessctl", "-q", "set", Math.max(2, Math.round(v * 100)) + "%"]) }
			}
			Slide {
				id: sound
				width: parent.width
				title: "Sound"; icon: "mute"; iconEnd: "vol"
				value: cc.sink && cc.sink.audio ? Math.min(1, cc.sink.audio.volume) : 0
				onMoved: v => { if (cc.sink && cc.sink.audio) { cc.sink.audio.muted = false; cc.sink.audio.volume = v } }
			}
			Capsule {
				id: tEdit
				anchors.horizontalCenter: parent.horizontalCenter
				width: editText.implicitWidth + 32; height: 30
				Text { id: editText; anchors.centerIn: parent; text: "Edit Controls"; color: "#ffffff"; font { family: Theme.font; pixelSize: 13 } }
				MouseArea { anchors.fill: parent; onClicked: Shell.openSettings("general") }
			}
		}
	}
}
