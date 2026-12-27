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
	// The compositor can leave parts of the first frames on screen (the sharp desktop showing through a panel,
	// or a faint copy of its edge). Drawing the whole layer again once the panel has settled clears them.
	Timer {
		id: settle
		property int left: 0
		interval: 400; repeat: true; running: left > 0
		onTriggered: { nudge.flip = !nudge.flip; left -= 1 }
	}
	onCurChanged: settle.left = cur === "" ? 0 : 3
	BackgroundEffect.blurRegion: win.cur === "cc" ? cc.blur : win.cur === "launchpad" ? padBlur : panelBlur
	Region { id: padBlur; item: pad; radius: 26 }
	Region {
		id: panelBlur
		item: win.cur === "spotlight" ? spot : win.cur === "menu" ? menu : win.cur === "notes" ? notes : null
		radius: win.cur === "menu" ? 12 : win.cur === "notes" ? 22 : 28
	}

	Rectangle { id: nudge; property bool flip: false; anchors.fill: parent; color: flip ? "#01000000" : "#00000000" }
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
	// MacDock's soft panel shadow: 30 px out, 8 px down, darkest alpha 52.
	GlassShadow { tile: pad; rings: 10; spread: 3; drop: 0.8; strength: 6 }
	Glass {
		id: pad
		visible: win.cur === "launchpad"
		anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: pad.rise }
		// MacDock's Applications panel: 916 x 627, centred. It rises 18 px as it opens and drops 8 px as it closes.
		readonly property real rise: !Theme.menuAnim ? 0 : Shell.panel === "launchpad" ? 18 * (1 - win.t) * (1 - win.t) : 8 * (1 - win.t)
		width: Math.min(916, win.width - 40)
		height: Math.min(627, win.height - 40 - 2 * Theme.barHeight)
		radius: 26
		// MacDock's panel tint: 148 of 255 when frosted; Liquid Glass scales it along the Clear to Tinted slider.
		color: Theme.dark ? Qt.rgba(30 / 255, 28 / 255, 34 / 255, Theme.contrast ? 0.94 : Math.min(0.92, 148 / 255 * (Prefs.glassLiquid ? 0.2 + 0.019 * Prefs.glassLevel : 1))) : Theme.glass
		opacity: win.t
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
		// "All" without a search stands in one block per category, in the order of the chips.
		readonly property var sections: {
			if (category !== "All" || padSearch.text) return shown.length ? [shown] : []
			const names = Object.keys(categories).slice(1)
			const blocks = names.map(() => []).concat([[]])
			for (const e of shown) {
				const i = names.findIndex(n => (e.categories || []).some(c => categories[n].includes(c)))
				blocks[i < 0 ? names.length : i].push(e)
			}
			return blocks.filter(b => b.length)
		}

		ColumnLayout {
			anchors { fill: parent; leftMargin: 20; rightMargin: 14; topMargin: 8; bottomMargin: 10 }
			spacing: 10
			// One panel, as in MacDock: the header is a type-to-search field named "Applications".
			RowLayout {
				Layout.fillWidth: true; Layout.rightMargin: 6; Layout.preferredHeight: 44
				spacing: 16
				Ico { Layout.leftMargin: 4; name: "apps"; size: 26; color: Theme.text; opacity: 0.75 }
				TextInput {
					id: padSearch
					Layout.fillWidth: true
					focus: Shell.panel == "launchpad"
					color: Theme.text; font { family: Theme.font; pixelSize: 27 }
					clip: true
					Keys.onReturnPressed: if (pad.shown.length > 0) Shell.launch(pad.shown[0])
					Text { visible: !parent.text; text: "Applications"; color: Theme.text; opacity: 0.53; font: parent.font }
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
						width: pt.implicitWidth + 30; height: 32; radius: 16
						color: on ? Qt.rgba(1, 1, 1, 0.94) : (pma.containsMouse ? Theme.fillStrong : Theme.fill)
						Text { id: pt; anchors.centerIn: parent; text: pill.modelData === "All" ? "All" : pill.modelData; color: pill.on ? "#1c1c1e" : Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.Medium } }
						MouseArea { id: pma; anchors.fill: parent; hoverEnabled: true; onClicked: pad.category = pill.modelData }
					}
				}
			}
			Flickable {
				id: grid
				Layout.fillWidth: true; Layout.fillHeight: true
				clip: true
				readonly property int columns: pad.iconSize > 70 ? 6 : pad.iconSize < 60 ? 8 : 7
				readonly property int cellWidth: Math.floor((width - 8) / columns)
				readonly property int cellHeight: pad.iconSize + 47
				contentWidth: width; contentHeight: sectionsColumn.height
				ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 6 }
				boundsBehavior: Flickable.StopAtBounds
				Connections { target: pad; function onShownChanged() { grid.contentY = 0 } }
				Column {
					id: sectionsColumn
					width: grid.width
					Repeater {
						model: pad.sections
						Column {
							id: section
							required property var modelData
							required property int index
							width: grid.width
							Item {
								visible: section.index > 0
								width: parent.width; height: 18
								Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 8; height: 1; color: Theme.dark ? Qt.rgba(1, 1, 1, 0.19) : Qt.rgba(0, 0, 0, 0.12) }
							}
							Flow {
								width: parent.width
								Repeater {
									model: section.modelData
									delegate: Item {
										id: cell
										required property var modelData
										width: grid.cellWidth; height: grid.cellHeight
										Rectangle { anchors { fill: parent; margins: 4 } radius: 12; color: cma.containsMouse && !pad.hoverLift ? Theme.fill : "transparent" }
										Column {
											anchors.centerIn: parent
											spacing: 6
											AppIcon {
												anchors.horizontalCenter: parent.horizontalCenter; size: pad.iconSize + 2; icon: cell.modelData.icon
												// Hover lift, as in MacDock; pressed dips.
												scale: cma.pressed ? 0.92 : (cma.containsMouse && pad.hoverLift ? 1.12 : 1)
												Behavior on scale { NumberAnimation { duration: cma.pressed ? 90 : 220; easing.type: Easing.OutCubic } }
											}
											Text {
												width: cell.width - 16; horizontalAlignment: Text.AlignHCenter
												text: cell.modelData.name; elide: Text.ElideRight
												color: Theme.text; font { family: Theme.font; pixelSize: 14 }
											}
										}
										MouseArea { id: cma; anchors.fill: parent; hoverEnabled: true; onClicked: Shell.launch(cell.modelData) }
									}

								}
							}
						}
					}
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
	// In its own file (ControlCentre.qml). Placed by x and y so that its blur regions know where it is.
	ControlCentre {
		id: cc
		visible: win.cur === "cc"
		x: win.width - width - 12
		y: Theme.barHeight + 8 + win.slide
		opacity: win.t; scale: win.zoom; transformOrigin: Item.TopRight
	}
}
