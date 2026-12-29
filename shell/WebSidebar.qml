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
	component Entry: SideRow {
		property bool on: false
		property int inset: 0
		icon: "web"; tint: "#0a84ff"
		selected: on; depth: inset > 0 ? 1 : 0
	}
	component Mark: Entry {
		id: me
		required property var modelData
		image: side.store.iconFor(modelData.u); label: modelData.t; tint: "#8e8e93"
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
	Text { x: 24; y: 92; text: ({ groups: "Tabs", bookmarks: "Bookmarks", reading: "Reading List", history: "History" })[win.sideTab]; color: Theme.text; font { family: Theme.font; pixelSize: 17; weight: Font.ExtraBold } }
	SideSearch {
		id: find
		visible: win.sideTab !== "groups"; y: 122
		onEdited: t => side.query = t.toLowerCase()
	}

	Flickable {
		anchors { fill: parent; topMargin: win.sideTab === "groups" ? 118 : 162; bottomMargin: 52 }
		contentHeight: lists.height; clip: true
		Column {
			id: lists
			width: parent.width

			// ----- Tab Groups -----
			Column {
				visible: win.sideTab === "groups"; width: parent.width; spacing: 0
				Entry { icon: win.priv ? "hand" : "tabs"; readonly property int n: win.groupId === "" ? win.tabs.length : win.plainSaved.length
					label: win.priv ? "Private" : n + (n === 1 ? " Tab" : " Tabs"); on: win.groupId === ""; onClicked: win.switchGroup("") }
				SideHead { visible: !win.priv; text: "Tab Groups" }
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
							anchors { fill: parent; leftMargin: ge.textX; rightMargin: 18 } verticalAlignment: TextInput.AlignVCenter; clip: true
							color: ge.on ? "#ffffff" : Theme.text; selectionColor: Theme.fillStrong; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
							onVisibleChanged: if (visible) { text = ge.modelData.name; forceActiveFocus(); selectAll() }
							onAccepted: { if (text.trim() !== "") side.store.saveGroup(ge.modelData.id, text.trim(), ge.modelData.tabs); side.renaming = "" }
							onActiveFocusChanged: if (!activeFocus && visible) side.renaming = ""
						}
					}
				}
				Entry { visible: !win.priv; icon: "plus"; tint: "#8e8e93"; label: "New Empty Tab Group"; onClicked: win.newGroup("Untitled", false) }
				Entry { visible: !win.priv && win.groupId === "" && win.serial().length > 0; icon: "plus"; tint: "#8e8e93"; label: "New Tab Group with " + win.serial().length + (win.serial().length === 1 ? " Tab" : " Tabs"); onClicked: win.newGroup("Untitled", true) }
				SideHead { text: "Open Tabs" }
				Repeater {
					model: win.tabs
					Entry {
						id: te
						required property var modelData
						required property int index
						image: modelData.icon; icon: modelData.url === "" ? "star" : "web"; tint: "#8e8e93"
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
						SideHead { text: dev.modelData.name }
						Repeater {
							model: dev.modelData.tabs
							Entry {
								required property var modelData
								image: side.store.iconFor(modelData.u); tint: "#8e8e93"; label: modelData.t || side.store.host(modelData.u)
								onClicked: m => win.newTab(modelData.u, { next: true })
							}
						}
					}
				}
			}

			// ----- Bookmarks -----
			Column {
				visible: win.sideTab === "bookmarks"; width: parent.width; spacing: 0
				SideHead { text: "Favourites"; topPadding: 8 }
				Repeater { model: side.store.favs.filter(b => side.query === "" || (b.t + b.u).toLowerCase().indexOf(side.query) >= 0); Mark {} }
				SideHead { visible: side.store.folders.length > 0 || side.store.marks.length > 0; text: "Bookmarks" }
				Repeater {
					model: side.store.folders
					Column {
						id: fo
						required property string modelData
						readonly property bool isOpen: !!side.openFolders[modelData] || side.query !== ""
						width: parent.width; spacing: 0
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
				Entry {
					id: addFolder
					icon: "plus"; tint: "#8e8e93"
					TextInput {
						id: nf
						x: addFolder.textX; width: parent.width - x - 18; height: parent.height; verticalAlignment: TextInput.AlignVCenter; clip: true
						color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.Bold }
						onAccepted: { side.store.addFolder(text); text = ""; focus = false }
						Text { visible: parent.text === ""; anchors.verticalCenter: parent.verticalCenter; text: "New Folder"; color: Theme.text2; font: parent.font }
					}
				}
			}

			// ----- Reading List -----
			Column {
				visible: win.sideTab === "reading"; width: parent.width; spacing: 4
				WSeg { x: 18; model: [[false, "All"], [true, "Unread"]]; value: side.unreadOnly; onPicked: v => side.unreadOnly = v }
				Item { width: 1; height: 4 }
				Repeater {
					model: side.store.reading.filter(r => (!side.unreadOnly || !r.read) && (side.query === "" || (r.t + r.u + r.d).toLowerCase().indexOf(side.query) >= 0))
					Rectangle {
						id: re
						required property var modelData
						x: 10; width: parent.width - 20; height: 66; radius: 9; color: rma.containsMouse ? Theme.fill : "transparent"
						Rectangle { visible: !re.modelData.read; x: 4; y: 13; width: 7; height: 7; radius: 3.5; color: Theme.accent }
						Text { x: 16; y: 8; width: parent.width - 26; elide: Text.ElideRight; text: re.modelData.t; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.Bold } }
						Text { x: 16; y: 27; width: parent.width - 26; elide: Text.ElideRight; text: side.store.host(re.modelData.u); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
						Text { x: 16; y: 43; width: parent.width - 26; elide: Text.ElideRight; text: re.modelData.d; color: Theme.text2; opacity: 0.8; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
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
				Text { visible: side.store.reading.length === 0; width: parent.width; topPadding: 30; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; text: "Save pages to read later with Share, Add to Reading List."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
			}

			// ----- History -----
			Column {
				visible: win.sideTab === "history"; width: parent.width; spacing: 0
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
						width: parent.width; height: modelData.head ? dayHead.height : dayRow.height
						SideHead { id: dayHead; visible: !!he.modelData.head; text: he.modelData.head || "" }
						Entry {
							id: dayRow
							visible: !he.modelData.head
							image: he.modelData.head ? "" : side.store.iconFor(he.modelData.u); tint: "#8e8e93"
							label: he.modelData.t || he.modelData.u || ""; note: he.modelData.at ? Qt.formatTime(new Date(he.modelData.at), "h:mm AP") : ""
							onClicked: m => {
								if (m.button === Qt.RightButton) side.menuAt(he, m, [["Open in New Tab", () => win.newTab(he.modelData.u, { next: true })], ["Copy Link", () => win.copy(he.modelData.u)], null, ["Delete", () => side.store.forget(he.modelData.u)]])
								else side.open(he.modelData.u, m)
							}
						}
					}
				}
				Text { visible: side.store.history.length === 0; width: parent.width; topPadding: 30; horizontalAlignment: Text.AlignHCenter; text: "No history"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
			}
		}
	}
	// what the list at hand can do, at the foot of the sidebar
	Rectangle {
		visible: win.sideTab === "history" && side.store.history.length > 0
		anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 20; rightMargin: 12; bottomMargin: 18 }
		height: 30; radius: 15; color: Theme.fill
		Text { anchors.centerIn: parent; text: "Clear History…"; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
		MouseArea { anchors.fill: parent; onClicked: win.pop = "clear" }
	}
}
