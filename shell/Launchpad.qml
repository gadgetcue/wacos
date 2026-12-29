import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
Glass {
	id: pad
	// From the overlay that hosts it.
	property real t: 0
	property string cur: ""
	property real screenW: 0
	property real screenH: 0
	visible: cur === "launchpad"
	anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: pad.rise }
	// MacDock's Applications panel: 916 x 627, centred. It rises 18 px as it opens and drops 8 px as it closes.
	readonly property real rise: !Theme.menuAnim ? 0 : Shell.panel === "launchpad" ? 18 * (1 - pad.t) * (1 - pad.t) : 8 * (1 - pad.t)
	width: Math.min(916, screenW - 40)
	height: Math.min(627, screenH - 40 - 2 * Theme.barHeight)
	radius: 26
	// MacDock's panel tint: 148 of 255 when frosted; Liquid Glass scales it along the Clear to Tinted slider.
	color: Theme.dark ? Qt.rgba(30 / 255, 28 / 255, 34 / 255, Theme.contrast ? 0.94 : Math.min(0.92, 148 / 255 * (Prefs.glassLiquid ? 0.2 + 0.019 * Prefs.glassLevel : 1))) : Theme.glass
	opacity: pad.t
	MouseArea { anchors.fill: parent; onClicked: pad.menu = null }
	onVisibleChanged: if (visible) { padSearch.text = ""; pad.category = "All"; pad.folder = ""; pad.menu = null; pad.renaming = ""; pad.asking = null; pad.said = "" }

	// ---- the person's own arrangement, as in MacDock: folders, names and hidden apps ----
	readonly property var folders: Prefs.opt("lp-folders", []) || []
	readonly property var hidden: Prefs.opt("lp-hidden", []) || []
	property string folder: ""       // id of the folder being looked into
	readonly property var openFolder: folders.find(f => f.id === folder) || null
	property var menu: null          // the right-click menu: { x, y, items }
	property string renaming: ""     // app id, or "folder:<id>"
	property var asking: null        // the app about to be uninstalled
	property string said: ""         // why something could not be done

	// Escape steps back before it closes the panel.
	function back() {
		if (menu) { menu = null; return true }
		if (asking) { asking = null; return true }
		if (renaming) { renaming = ""; padSearch.forceActiveFocus(); return true }
		if (folder) { folder = ""; return true }
		return false
	}
	function folderOf(id) { return folders.find(f => f.apps.indexOf(id) >= 0) || null }
	// Takes an app out of every folder and, if a folder is named, puts it there. Empty folders go.
	function move(id, to) {
		const list = folders.map(f => ({ id: f.id, name: f.name, apps: f.apps.filter(a => a !== id) }))
		if (to === "new") list.push({ id: "f" + Date.now(), name: "Folder", apps: [id] })
		else if (to) { const f = list.find(x => x.id === to); if (f) f.apps.push(id) }
		Prefs.setOpt("lp-folders", list.filter(f => f.apps.length))
		if (!list.some(f => f.id === folder && f.apps.length)) folder = ""
	}
	function rename(key, name) {
		if (key.startsWith("folder:")) {
			const id = key.slice(7)
			if (name.trim()) Prefs.setOpt("lp-folders", folders.map(f => f.id === id ? { id: f.id, name: name.trim(), apps: f.apps } : f))
		} else {
			const names = Object.assign({}, Prefs.opt("lp-names", {}))
			const e = DesktopEntries.byId(key)
			if (name.trim() && (!e || name.trim() !== e.name)) names[key] = name.trim(); else delete names[key]
			Prefs.setOpt("lp-names", names)
		}
		renaming = ""; padSearch.forceActiveFocus()
	}
	function menuFor(tile, item, x, y) {
		const m = [], p = item.mapToItem(pad, x, y)
		if (tile.folder) {
			const f = tile.folder
			m.push({ text: "Open Folder", act: () => pad.folder = f.id })
			m.push({ text: "Rename", act: () => pad.renaming = "folder:" + f.id })
			m.push({ text: "Dissolve Folder", act: () => Prefs.setOpt("lp-folders", folders.filter(o => o.id !== f.id)) })
		} else {
			const e = tile.app, id = e.id, inside = folderOf(id), docked = Prefs.pinned.indexOf(id) >= 0, away = Shell.listHas("lp-hidden", id)
			m.push({ text: "Open", act: () => Shell.launch(e) })
			if (away) m.push({ text: "Unhide", act: () => Shell.listSet("lp-hidden", id, false) })
			else {
				m.push({ text: "Rename", act: () => pad.renaming = id })
				const names = Prefs.opt("lp-names", {})
				if (names[id]) m.push({ text: "Reset Name", act: () => pad.rename(id, "") })
				m.push({ text: docked ? "Remove from Dock" : "Add to Dock", act: () => Shell.pin(id, !docked) })
				m.push({ head: "Move to Folder" })
				for (const f of folders) if (!inside || f.id !== inside.id) m.push({ text: f.name, act: () => pad.move(id, f.id) })
				m.push({ text: "New Folder", act: () => pad.move(id, "new") })
				if (inside) m.push({ text: "Remove from Folder", act: () => pad.move(id, "") })
				m.push({ head: "" })
				m.push({ text: "Hide App", act: () => Shell.listSet("lp-hidden", id, true) })
			}
			if (!id.startsWith("org.wacos.")) m.push({ text: "Uninstall…", act: () => pad.asking = e })
		}
		menu = { x: p.x, y: p.y, items: m }
	}
	Process {
		id: remover
		stderr: StdioCollector { id: removerSaid }
		stdout: StdioCollector { id: removerOut }
		onExited: code => { if (code !== 0) pad.said = (removerSaid.text || removerOut.text).trim().split("\n").pop() || "The app was not removed." }
	}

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
		const away = hidden.indexOf(e.id) >= 0
		if (category === "Hidden") return away && (!padSearch.text || pad.matches(e, padSearch.text))
		if (away) return false
		if (padSearch.text) return pad.matches(e, padSearch.text)
		if (openFolder) return openFolder.apps.indexOf(e.id) >= 0
		const want = categories[category]
		if (!want) return true
		return (e.categories || []).some(c => want.includes(c))
	})
	function matches(e, q) {
		q = q.toLowerCase()
		return Shell.appName(e).toLowerCase().includes(q) || e.name.toLowerCase().includes(q) || (e.genericName || "").toLowerCase().includes(q) || (e.keywords || []).some(k => k.toLowerCase().includes(q))
	}
	// Tiles, not apps: { app } or { folder }. "All" stands folders first, then one block per category.
	readonly property var sections: {
		const tiles = list => list.map(e => ({ app: e }))
		if (category !== "All" || padSearch.text || openFolder) return shown.length ? [tiles(shown)] : []
		const inside = [].concat(...folders.map(f => f.apps))
		const loose = shown.filter(e => inside.indexOf(e.id) < 0)
		const names = Object.keys(categories).slice(1)
		const blocks = names.map(() => []).concat([[]])
		for (const e of loose) {
			const i = names.findIndex(n => (e.categories || []).some(c => categories[n].includes(c)))
			blocks[i < 0 ? names.length : i].push(e)
		}
		const held = folders.filter(f => f.apps.some(id => shown.some(e => e.id === id))).map(f => ({ folder: f }))
		return (held.length ? [held] : []).concat(blocks.filter(x => x.length).map(tiles))
	}

	ColumnLayout {
		anchors { fill: parent; leftMargin: 20; rightMargin: 14; topMargin: 8; bottomMargin: 10 }
		spacing: 10
		// One panel, as in MacDock: the header is a type-to-search field named "Applications".
		RowLayout {
			Layout.fillWidth: true; Layout.rightMargin: 6; Layout.preferredHeight: 44
			spacing: 16
			Ico { Layout.leftMargin: 4; visible: !pad.openFolder; name: "apps"; size: 26; color: Theme.text; opacity: 0.75 }
			// Inside a folder the header goes back and shows its name, which can be clicked to change it.
			Rectangle {
				visible: !!pad.openFolder
				Layout.preferredWidth: 30; Layout.preferredHeight: 30; radius: 15
				color: backMa.containsMouse ? Theme.fillStrong : Theme.fill
				Ico { anchors.centerIn: parent; name: "chevron"; rotation: 180; size: 16; color: Theme.text }
				MouseArea { id: backMa; anchors.fill: parent; hoverEnabled: true; onClicked: pad.folder = "" }
			}
			Item {
				visible: !!pad.openFolder
				Layout.fillWidth: true; Layout.preferredHeight: 36
				Text {
					visible: !folderName.visible
					anchors.verticalCenter: parent.verticalCenter
					text: pad.openFolder ? pad.openFolder.name : ""; color: Theme.text; font { family: Theme.font; pixelSize: 24; weight: Font.Bold }
					MouseArea { anchors.fill: parent; onClicked: pad.renaming = "folder:" + pad.folder }
				}
				TextInput {
					id: folderName
					visible: pad.renaming === "folder:" + pad.folder
					anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
					color: Theme.text; font { family: Theme.font; pixelSize: 24; weight: Font.Bold }
					onVisibleChanged: if (visible) { text = pad.openFolder ? pad.openFolder.name : ""; forceActiveFocus(); selectAll() }
					onAccepted: pad.rename(pad.renaming, text)
				}
			}
			TextInput {
				id: padSearch
				Layout.fillWidth: true
				focus: Shell.panel == "launchpad"
				visible: !pad.openFolder
				color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 27 }
				clip: true
				Keys.onReturnPressed: if (text && pad.shown.length > 0) Shell.launch(pad.shown[0])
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
			visible: !pad.openFolder
			Repeater {
				model: Object.keys(pad.categories).concat(pad.hidden.length ? ["Hidden"] : [])
				Rectangle {
					id: pill
					required property string modelData
					readonly property bool on: pad.category === modelData
					width: pt.implicitWidth + 30; height: 32; radius: 16
					color: on ? Qt.rgba(1, 1, 1, 0.94) : (pma.containsMouse ? Theme.fillStrong : Theme.fill)
					Text { id: pt; anchors.centerIn: parent; text: pill.modelData; color: pill.on ? "#1c1c1e" : Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold } }
					MouseArea { id: pma; anchors.fill: parent; hoverEnabled: true; onClicked: { pad.menu = null; pad.category = pill.modelData } }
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
									readonly property var app: modelData.app || null
									readonly property var fold: modelData.folder || null
									readonly property string key: app ? app.id : "folder:" + fold.id
									readonly property string name: app ? Shell.appName(app) : fold.name
									readonly property bool editing: pad.renaming === key && !(fold && pad.openFolder)
									width: grid.cellWidth; height: grid.cellHeight
									Rectangle { anchors { fill: parent; margins: 4 } radius: 12; color: cma.containsMouse && !pad.hoverLift ? Theme.fill : "transparent" }
									Column {
										anchors.centerIn: parent
										spacing: 6
										Item {
											anchors.horizontalCenter: parent.horizontalCenter
											width: pad.iconSize + 2; height: width
											// Hover lift, as in MacDock; pressed dips.
											scale: cma.pressed ? 0.92 : (cma.containsMouse && pad.hoverLift ? 1.12 : 1)
											Behavior on scale { NumberAnimation { duration: cma.pressed ? 90 : 220; easing.type: Easing.OutCubic } }
											AppIcon { visible: !!cell.app; anchors.fill: parent; size: parent.width; icon: cell.app ? cell.app.icon : "" }
											// A folder shows its first nine apps.
											Rectangle {
												visible: !!cell.fold
												anchors { fill: parent; margins: 2 } radius: width * 0.26
												color: Theme.fillStrong
												Grid {
													readonly property int cell: Math.floor((pad.iconSize - 16) / 3)
													x: Math.round((parent.width - 3 * cell - 2 * spacing) / 2); y: x; columns: 3; spacing: 2
													Repeater {
														model: cell.fold ? cell.fold.apps.slice(0, 9) : []
														AppIcon { required property var modelData; size: Math.floor((pad.iconSize - 16) / 3); icon: (DesktopEntries.byId(modelData) || {}).icon || "" }
													}
												}
											}
										}
										Item {
											width: cell.width - 16; height: nameText.implicitHeight
											Text {
												id: nameText
												visible: !cell.editing
												width: parent.width; horizontalAlignment: Text.AlignHCenter
												text: cell.name; elide: Text.ElideRight
												color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 14 }
											}
											Rectangle { visible: cell.editing; anchors { fill: nameEdit; margins: -3 } radius: 5; color: Theme.fillStrong }
											TextInput {
												id: nameEdit
												visible: cell.editing
												width: parent.width; horizontalAlignment: TextInput.AlignHCenter; clip: true
												color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 14 }
												onVisibleChanged: if (visible) { text = cell.name; forceActiveFocus(); selectAll() }
												onAccepted: pad.rename(cell.key, text)
											}
										}
									}
									MouseArea {
										id: cma
										anchors.fill: parent; z: -1; hoverEnabled: true
										acceptedButtons: Qt.LeftButton | Qt.RightButton
										onClicked: e => {
											if (e.button === Qt.RightButton) pad.menuFor(cell.modelData, cell, e.x, e.y)
											else if (pad.menu) pad.menu = null
											else if (cell.fold) pad.folder = cell.fold.id
											else Shell.launch(cell.app)
										}
									}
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
			text: "No apps found"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 14 }
		}
	}

	// ---- right-click menu ----
	MouseArea { anchors.fill: parent; visible: !!pad.menu; acceptedButtons: Qt.AllButtons; onClicked: pad.menu = null }
	Rectangle {
		visible: !!pad.menu
		width: 220; height: Math.min(pad.height - 16, menuCol.implicitHeight + 12); radius: 12
		x: pad.menu ? Math.round(Math.max(8, Math.min(pad.width - width - 8, pad.menu.x))) : 0
		y: pad.menu ? Math.round(Math.max(8, Math.min(pad.height - height - 8, pad.menu.y))) : 0
		color: Theme.dark ? Qt.rgba(0.15, 0.15, 0.17, 0.97) : Qt.rgba(0.97, 0.97, 0.98, 0.98)
		border.width: 1; border.color: Theme.line
		MouseArea { anchors.fill: parent }
		Flickable {
			anchors { fill: parent; margins: 6 }
			clip: true; contentHeight: menuCol.implicitHeight; boundsBehavior: Flickable.StopAtBounds
			Column {
				id: menuCol
				width: parent.width
				Repeater {
					model: pad.menu ? pad.menu.items : []
					Item {
						id: mi
						required property var modelData
						readonly property bool head: modelData.head !== undefined
						width: menuCol.width; height: head ? (modelData.head ? 24 : 9) : 26
						Rectangle { visible: mi.head; y: 4; width: parent.width - 8; x: 4; height: 1; color: Theme.line }
						Text { visible: mi.head; x: 10; y: 8; text: mi.modelData.head || ""; color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.Bold } }
						Rectangle {
							visible: !mi.head; anchors.fill: parent; radius: 7
							color: mm.containsMouse ? Theme.accent : "transparent"
							Text { x: 10; width: parent.width - 20; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: mi.modelData.text || ""; color: mm.containsMouse ? Theme.accentText : Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
							MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; onClicked: { const act = mi.modelData.act; pad.menu = null; act() } }
						}
					}
				}
			}
		}
	}
	// ---- uninstall ----
	Rectangle {
		anchors.fill: parent; radius: pad.radius
		visible: !!pad.asking || pad.said !== ""
		color: Qt.rgba(0, 0, 0, 0.35)
		MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
		Rectangle {
			anchors.centerIn: parent; width: 330; height: ask.implicitHeight + 36; radius: 20
			color: Theme.dark ? Qt.rgba(0.17, 0.17, 0.19, 1) : "#f6f6f8"
			Column {
				id: ask
				x: 20; y: 18; width: parent.width - 40; spacing: 10
				Text { width: parent.width; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; text: pad.said !== "" ? "Not removed" : "Uninstall “" + Shell.appName(pad.asking) + "”?"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.ExtraBold } }
				Text { width: parent.width; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; text: pad.said !== "" ? pad.said : "The app is removed from this computer. Your files stay."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
				Row {
					anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
					UiButton { visible: pad.said === ""; text: "Cancel"; onClicked: pad.asking = null }
					UiButton {
						text: pad.said !== "" ? "OK" : "Uninstall"
						onClicked: {
							if (pad.said !== "") { pad.said = ""; return }
							remover.command = ["wacos-sysinfo", "uninstall", pad.asking.id]
							remover.running = true
							pad.asking = null
						}
					}
				}
			}
		}
	}
}
