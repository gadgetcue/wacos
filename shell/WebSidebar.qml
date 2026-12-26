import QtQuick

// The Web app's sidebar: Tab Groups, bookmarks, the Reading List and history.
Item {
	id: side
	required property var win
	readonly property var store: win.store
	property string query: ""
	property var openFolders: ({})
	property string renaming: ""        // id of the Tab Group being renamed
	property bool unreadOnly: false
	SidePanel {}

	function menuAt(item, m, list) { const at = item.mapToItem(win.menuLayer, m.x, m.y); win.showMenu(at.x, at.y, list) }
	function open(u, m) { if (m && (m.button === Qt.MiddleButton || (m.modifiers & Qt.ControlModifier))) win.newTab(u, { next: true, background: true }); else if (win.cur && win.cur.url === "") win.go(u); else win.newTab(u, { next: true }) }
	function dayName(ms) {
		const d = new Date(ms), now = new Date(), a = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime()
		return ms >= a ? "Today" : ms >= a - 864e5 ? "Yesterday" : Qt.formatDate(d, "dddd, d MMMM")
	}

	// a row of a list: icon, name, something small on the right
	component Entry: Rectangle {
		id: e
		property string icon: ""
		property string image: ""
		property string label
		property string note: ""
		property bool on: false
		property color tint: Theme.accent
		property int inset: 0
		signal clicked(var mouse)
		width: parent ? parent.width : 0; height: 30; radius: 8
		color: on ? Theme.accent : ema.containsMouse ? Theme.fill : "transparent"
		Image { id: pic; x: 8 + e.inset; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; sourceSize: Qt.size(32, 32); source: e.image; visible: status === Image.Ready; asynchronous: true }
		WIco { visible: !pic.visible; x: 8 + e.inset; anchors.verticalCenter: parent.verticalCenter; name: e.icon || "web"; size: 16; color: e.on ? "#ffffff" : e.tint }
		Text { x: 32 + e.inset; width: parent.width - x - 10 - nt.implicitWidth; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: e.label; color: e.on ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: 13; weight: e.on ? Font.DemiBold : Font.Normal } }
		Text { id: nt; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } text: e.note; color: e.on ? "#ffffff" : Theme.text2; font { family: Theme.font; pixelSize: 11 } }
		MouseArea { id: ema; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton; onClicked: m => e.clicked(m) }
	}
	component Label: Text { leftPadding: 8; topPadding: 12; bottomPadding: 5; color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold } }

	component Mark: Entry {
		id: me
		required property var modelData
		image: side.store.iconFor(modelData.u); label: modelData.t; tint: Theme.text2
		onClicked: m => {
			if (m.button === Qt.RightButton) side.menuAt(me, m, [["Open in New Tab", () => win.newTab(modelData.u, { next: true })], ["Open in New Window", () => win.wantWindow({ urls: [modelData.u] })],
				["Copy Link", () => win.copy(modelData.u)], null, ["Delete", () => side.store.removeMark(modelData.u)]])
			else side.open(modelData.u, m)
		}
	}
	// which list is showing
	WSeg {
		x: 20; y: 50; cell: (side.width - 36) / 4 - 1
		model: [["groups", "", "tabs"], ["bookmarks", "", "book"], ["reading", "", "glasses"], ["history", "", "clock"]]
		value: win.sideTab; onPicked: v => { win.sideTab = v; side.query = ""; find.text = "" }
	}
	Text { x: 24; y: 92; text: ({ groups: "Tabs", bookmarks: "Bookmarks", reading: "Reading List", history: "History" })[win.sideTab]; color: Theme.text; font { family: Theme.font; pixelSize: 17; weight: Font.Bold } }
	Rectangle {
		visible: win.sideTab !== "groups"
		x: 18; y: 124; width: side.width - 34; height: 28; radius: 14; color: Theme.fill
		WIco { x: 9; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 13; color: Theme.text2 }
		TextInput {
			id: find
			anchors { fill: parent; leftMargin: 28; rightMargin: 10 } verticalAlignment: TextInput.AlignVCenter; clip: true
			color: Theme.text; selectionColor: Theme.accent; font { family: Theme.font; pixelSize: 12 }
			onTextEdited: side.query = text.toLowerCase()
			Text { visible: parent.text === ""; anchors.verticalCenter: parent.verticalCenter; text: "Search"; color: Theme.text2; font: parent.font }
		}
	}

	Flickable {
		anchors { fill: parent; leftMargin: 16; rightMargin: 8; topMargin: win.sideTab === "groups" ? 122 : 160; bottomMargin: 52 }
		contentHeight: lists.height; clip: true
		Column {
			id: lists
			width: parent.width

			// ----- Tab Groups -----
			Column {
				visible: win.sideTab === "groups"; width: parent.width; spacing: 2
				Entry { icon: win.priv ? "hand" : "tabs"; readonly property int n: win.groupId === "" ? win.tabs.length : win.plainSaved.length
					label: win.priv ? "Private" : n + (n === 1 ? " Tab" : " Tabs"); on: win.groupId === ""; onClicked: win.switchGroup("") }
				Label { visible: !win.priv; text: "Tab Groups" }
				Repeater {
					model: win.priv ? [] : side.store.groups
					Entry {
						id: ge
						required property var modelData
						icon: "tabgroup"; on: win.groupId === modelData.id
						label: side.renaming === modelData.id ? "" : modelData.name
						note: side.renaming === modelData.id ? "" : String(on ? win.tabs.length : modelData.tabs.length)
						onClicked: m => {
							if (m.button === Qt.RightButton) side.menuAt(ge, m, [["Open", () => win.switchGroup(modelData.id)], ["Rename", () => { side.renaming = modelData.id }],
								["Open in New Window", () => win.wantWindow({ urls: modelData.tabs.map(t => t.u) }), { dim: modelData.tabs.length === 0 }], null,
								["Delete Tab Group", () => { if (win.groupId === modelData.id) win.switchGroup(""); side.store.removeGroup(modelData.id) }]])
							else win.switchGroup(modelData.id)
						}
						TextInput {
							visible: side.renaming === ge.modelData.id
							anchors { fill: parent; leftMargin: 32; rightMargin: 8 } verticalAlignment: TextInput.AlignVCenter; clip: true
							color: ge.on ? "#ffffff" : Theme.text; selectionColor: Theme.fillStrong; font { family: Theme.font; pixelSize: 13 }
							onVisibleChanged: if (visible) { text = ge.modelData.name; forceActiveFocus(); selectAll() }
							onAccepted: { if (text.trim() !== "") side.store.saveGroup(ge.modelData.id, text.trim(), ge.modelData.tabs); side.renaming = "" }
							onActiveFocusChanged: if (!activeFocus && visible) side.renaming = ""
						}
					}
				}
				Entry { visible: !win.priv; icon: "plus"; tint: Theme.text2; label: "New Empty Tab Group"; onClicked: win.newGroup("Untitled", false) }
				Entry { visible: !win.priv && win.groupId === "" && win.serial().length > 0; icon: "plus"; tint: Theme.text2; label: "New Tab Group with " + win.serial().length + (win.serial().length === 1 ? " Tab" : " Tabs"); onClicked: win.newGroup("Untitled", true) }
				Label { text: "Open Tabs" }
				Repeater {
					model: win.tabs
					Entry {
						id: te
						required property var modelData
						required property int index
						image: modelData.icon; icon: modelData.url === "" ? "star" : "web"; tint: Theme.text2
						label: modelData.url === "" ? "Start Page" : modelData.title || side.store.host(modelData.url); on: win.cur === modelData; note: modelData.pinned ? "Pinned" : ""
						onClicked: m => { if (m.button === Qt.RightButton) { const at = te.mapToItem(win.menuLayer, m.x, m.y); win.tabMenu(modelData, at.x, at.y) } else if (m.button === Qt.MiddleButton) win.closeTab(modelData); else win.select(index) }
					}
				}
				// tabs open on your other computers, when sync is on
				Repeater {
					model: win.priv ? [] : side.store.sync.others
					Column {
						id: dev
						required property var modelData
						width: parent.width
						Label { text: dev.modelData.name }
						Repeater {
							model: dev.modelData.tabs
							Entry {
								required property var modelData
								image: side.store.iconFor(modelData.u); tint: Theme.text2; label: modelData.t || side.store.host(modelData.u)
								onClicked: m => win.newTab(modelData.u, { next: true })
							}
						}
					}
				}
			}

			// ----- Bookmarks -----
			Column {
				visible: win.sideTab === "bookmarks"; width: parent.width; spacing: 2
				Label { text: "Favourites"; topPadding: 2 }
				Repeater { model: side.store.favs.filter(b => side.query === "" || (b.t + b.u).toLowerCase().indexOf(side.query) >= 0); Mark {} }
				Label { visible: side.store.folders.length > 0 || side.store.marks.length > 0; text: "Bookmarks" }
				Repeater {
					model: side.store.folders
					Column {
						id: fo
						required property string modelData
						readonly property bool isOpen: !!side.openFolders[modelData] || side.query !== ""
						width: parent.width; spacing: 2
						Entry {
							id: fe
							icon: "folder"; label: fo.modelData; note: String(side.store.marks.filter(b => b.f === fo.modelData).length)
							onClicked: m => {
								if (m.button === Qt.RightButton) side.menuAt(fe, m, [["Open All in Tabs", () => side.store.marks.filter(b => b.f === fo.modelData).forEach(b => win.newTab(b.u, { background: true }))], null, ["Delete Folder", () => side.store.removeFolder(fo.modelData)]])
								else { const o = Object.assign({}, side.openFolders); o[fo.modelData] = !o[fo.modelData]; side.openFolders = o }
							}
						}
						Repeater { model: fo.isOpen ? side.store.marks.filter(b => b.f === fo.modelData && (side.query === "" || (b.t + b.u).toLowerCase().indexOf(side.query) >= 0)) : []; Mark { inset: 16 } }
					}
				}
				Repeater { model: side.store.marks.filter(b => !b.f && (side.query === "" || (b.t + b.u).toLowerCase().indexOf(side.query) >= 0)); Mark {} }
				Rectangle {
					width: parent.width; height: 30; radius: 8; color: nf.activeFocus ? Theme.fill : "transparent"
					WIco { x: 8; anchors.verticalCenter: parent.verticalCenter; name: "plus"; size: 15; color: Theme.text2 }
					TextInput {
						id: nf
						anchors { fill: parent; leftMargin: 32; rightMargin: 8 } verticalAlignment: TextInput.AlignVCenter; clip: true
						color: Theme.text; font { family: Theme.font; pixelSize: 13 }
						onAccepted: { side.store.addFolder(text); text = ""; focus = false }
						Text { visible: parent.text === ""; anchors.verticalCenter: parent.verticalCenter; text: "New Folder"; color: Theme.text2; font: parent.font }
					}
				}
			}

			// ----- Reading List -----
			Column {
				visible: win.sideTab === "reading"; width: parent.width; spacing: 4
				WSeg { model: [[false, "All"], [true, "Unread"]]; value: side.unreadOnly; onPicked: v => side.unreadOnly = v }
				Item { width: 1; height: 4 }
				Repeater {
					model: side.store.reading.filter(r => (!side.unreadOnly || !r.read) && (side.query === "" || (r.t + r.u + r.d).toLowerCase().indexOf(side.query) >= 0))
					Rectangle {
						id: re
						required property var modelData
						width: parent.width; height: 66; radius: 10; color: rma.containsMouse ? Theme.fill : "transparent"
						Rectangle { visible: !re.modelData.read; x: 4; y: 13; width: 7; height: 7; radius: 3.5; color: Theme.accent }
						Text { x: 16; y: 8; width: parent.width - 26; elide: Text.ElideRight; text: re.modelData.t; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
						Text { x: 16; y: 27; width: parent.width - 26; elide: Text.ElideRight; text: side.store.host(re.modelData.u); color: Theme.text2; font { family: Theme.font; pixelSize: 11 } }
						Text { x: 16; y: 43; width: parent.width - 26; elide: Text.ElideRight; text: re.modelData.d; color: Theme.text2; opacity: 0.8; font { family: Theme.font; pixelSize: 11 } }
						MouseArea {
							id: rma; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
							onClicked: m => {
								if (m.button === Qt.RightButton) side.menuAt(re, m, [["Open in New Tab", () => win.newTab(re.modelData.u, { next: true })], [re.modelData.read ? "Mark as Unread" : "Mark as Read", () => side.store.markRead(re.modelData.u, !re.modelData.read)],
									["Copy Link", () => win.copy(re.modelData.u)], null, ["Remove Item", () => side.store.removeReading(re.modelData.u)]])
								else { side.store.markRead(re.modelData.u, true); side.open(re.modelData.u, m) }
							}
						}
					}
				}
				Text { visible: side.store.reading.length === 0; width: parent.width; topPadding: 30; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; text: "Save pages to read later with Share, Add to Reading List."; color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
			}

			// ----- History -----
			Column {
				visible: win.sideTab === "history"; width: parent.width; spacing: 2
				Repeater {
					model: {
						if (win.sideTab !== "history") return []
						const out = []; let last = ""
						for (const h of side.store.history) {
							if (side.query !== "" && (h.t + h.u).toLowerCase().indexOf(side.query) < 0) continue
							const d = side.dayName(h.at)
							if (d !== last) { out.push({ head: d }); last = d }
							out.push(h)
							if (out.length > 300) break
						}
						return out
					}
					Item {
						id: he
						required property var modelData
						width: parent.width; height: modelData.head ? 30 : 30
						Label { visible: !!he.modelData.head; text: he.modelData.head || "" }
						Entry {
							visible: !he.modelData.head
							image: he.modelData.head ? "" : side.store.iconFor(he.modelData.u); tint: Theme.text2
							label: he.modelData.t || he.modelData.u || ""; note: he.modelData.at ? Qt.formatTime(new Date(he.modelData.at), "h:mm AP") : ""
							onClicked: m => {
								if (m.button === Qt.RightButton) side.menuAt(he, m, [["Open in New Tab", () => win.newTab(he.modelData.u, { next: true })], ["Copy Link", () => win.copy(he.modelData.u)], null, ["Delete", () => side.store.forget(he.modelData.u)]])
								else side.open(he.modelData.u, m)
							}
						}
					}
				}
				Text { visible: side.store.history.length === 0; width: parent.width; topPadding: 30; horizontalAlignment: Text.AlignHCenter; text: "No history"; color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
			}
		}
	}
	// what the list at hand can do, at the foot of the sidebar
	Rectangle {
		visible: win.sideTab === "history" && side.store.history.length > 0
		anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 20; rightMargin: 12; bottomMargin: 18 }
		height: 30; radius: 15; color: Theme.fill
		Text { anchors.centerIn: parent; text: "Clear History…"; color: Theme.text; font { family: Theme.font; pixelSize: 12 } }
		MouseArea { anchors.fill: parent; onClicked: win.pop = "clear" }
	}
}
