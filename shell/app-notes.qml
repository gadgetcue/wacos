//@ pragma UseQApplication
//@ pragma AppId org.wacos.Notes
import Quickshell
import QtQuick

// Notes: folders on the left, the notes of a folder in the middle, the chosen note on the right.
ShellRoot {
	AppWindow {
		id: win
		title: "Notes"
		implicitWidth: 860
		implicitHeight: 540
		minimumSize: Qt.size(640, 380)

		AppStore { id: db; name: "notes" }
		readonly property var folders: ["All Notes"].concat((db.extra.folders || ["Notes"]))
		property string folder: "All Notes"
		property string query: ""
		property real current: -1 // id of the open note
		readonly property var shown: db.items.filter(n => (folder === "All Notes" || n.folder === folder)
			&& (query === "" || (n.text || "").toLowerCase().indexOf(query.toLowerCase()) >= 0)).sort((a, b) => (b.pinned ? 1 : 0) - (a.pinned ? 1 : 0) || b.at - a.at)
		readonly property var note: db.items.find(n => n.id === current) || null

		function titleOf(n) { const t = (n.text || "").split("\n")[0].trim(); return t === "" ? "New Note" : t }
		function restOf(n) { const l = (n.text || "").split("\n").slice(1).join(" ").trim(); return l === "" ? "No additional text" : l }
		function when(ms) {
			const d = new Date(ms), now = new Date()
			return d.toDateString() === now.toDateString() ? Qt.formatTime(d, "h:mm AP") : Qt.formatDate(d, "dd-MMM-yy")
		}
		function update(fn) { const list = db.items.slice(); fn(list); db.items = list }
		function add() {
			const id = Date.now()
			update(l => l.push({ id: id, folder: folder === "All Notes" ? (folders[1] || "Notes") : folder, text: "", at: id, pinned: false }))
			current = id; editor.forceActiveFocus()
		}
		function remove() { if (!note) return; const id = current; current = -1; update(l => { const i = l.findIndex(n => n.id === id); if (i >= 0) l.splice(i, 1) }) }
		function setText(t) { if (!note || note.text === t) return; const id = current; update(l => { const i = l.findIndex(n => n.id === id); if (i >= 0) l[i] = Object.assign({}, l[i], { text: t, at: Date.now() }) }) }
		function togglePin() { if (!note) return; const id = current; update(l => { const i = l.findIndex(n => n.id === id); if (i >= 0) l[i] = Object.assign({}, l[i], { pinned: !l[i].pinned }) }) }
		function addFolder(name) {
			name = name.trim(); if (name === "" || folders.indexOf(name) >= 0) return
			const e = Object.assign({}, db.extra); e.folders = (db.extra.folders || ["Notes"]).concat([name]); db.extra = e
		}

		// Folders
		Rectangle {
			id: side
			anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
			width: 190; color: win.side
			Column {
				anchors { fill: parent; margins: 8 }
				spacing: 2
				Repeater {
					model: win.folders
					Rectangle {
						id: fr
						required property string modelData
						width: parent.width; height: 30; radius: 8
						color: win.folder === modelData ? Theme.fillStrong : (fma.containsMouse ? Theme.fill : "transparent")
						Ico { x: 8; anchors.verticalCenter: parent.verticalCenter; name: "folder"; size: 16; color: "#ffcc33" }
						Text { x: 32; anchors.verticalCenter: parent.verticalCenter; text: fr.modelData; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.Medium } }
						Text { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } text: db.items.filter(n => fr.modelData === "All Notes" || n.folder === fr.modelData).length; color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
						MouseArea { id: fma; anchors.fill: parent; hoverEnabled: true; onClicked: win.folder = fr.modelData }
					}
				}
			}
			Rectangle {
				anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8 }
				height: 28; radius: 8; color: newFolder.activeFocus ? Theme.fill : "transparent"
				Text { x: 8; anchors.verticalCenter: parent.verticalCenter; text: "+"; color: Theme.text2; font { family: Theme.font; pixelSize: 15 } }
				TextInput {
					id: newFolder
					anchors { fill: parent; leftMargin: 26; rightMargin: 8 }
					verticalAlignment: TextInput.AlignVCenter
					color: Theme.text; font { family: Theme.font; pixelSize: 13 }
					onAccepted: { win.addFolder(text); text = ""; focus = false }
					Text { visible: parent.text === ""; anchors.verticalCenter: parent.verticalCenter; text: "New Folder"; color: Theme.text2; font: parent.font }
				}
			}
			Rectangle { anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: 1; color: win.sep }
		}

		// List
		Item {
			id: list
			anchors { left: side.right; top: parent.top; bottom: parent.bottom }
			width: 230
			Rectangle {
				id: search
				x: 10; y: 10; width: parent.width - 20; height: 28; radius: 14; color: Theme.fill
				Ico { x: 9; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 14; color: Theme.text2 }
				TextInput {
					anchors { fill: parent; leftMargin: 30; rightMargin: 10 }
					verticalAlignment: TextInput.AlignVCenter; clip: true
					color: Theme.text; font { family: Theme.font; pixelSize: 13 }
					onTextChanged: win.query = text
					Text { visible: parent.text === ""; anchors.verticalCenter: parent.verticalCenter; text: "Search"; color: Theme.text2; font: parent.font }
				}
			}
			ListView {
				anchors { fill: parent; topMargin: 48; leftMargin: 8; rightMargin: 8; bottomMargin: 8 }
				clip: true; spacing: 2
				model: win.shown
				delegate: Rectangle {
					id: row
					required property var modelData
					width: ListView.view.width; height: 54; radius: 10
					color: win.current === modelData.id ? "#c9a227" : (rma.containsMouse ? Theme.fill : "transparent")
					Text { x: 10; y: 8; width: parent.width - 20; elide: Text.ElideRight; text: (row.modelData.pinned ? "• " : "") + win.titleOf(row.modelData); color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
					Text { x: 10; y: 29; width: parent.width - 20; elide: Text.ElideRight; text: win.when(row.modelData.at) + "  " + win.restOf(row.modelData); color: win.current === row.modelData.id ? Theme.text : Theme.text2; font { family: Theme.font; pixelSize: 12 } }
					MouseArea { id: rma; anchors.fill: parent; hoverEnabled: true; onClicked: win.current = row.modelData.id }
				}
			}
			Text { visible: win.shown.length === 0; anchors.centerIn: parent; text: "No Notes"; color: Theme.text2; font { family: Theme.font; pixelSize: 13 } }
			Rectangle { anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: 1; color: win.sep }
		}

		// Editor
		Item {
			anchors { left: list.right; right: parent.right; top: parent.top; bottom: parent.bottom }
			Row {
				x: 12; y: 8; spacing: 4
				Repeater {
					model: [["pen", "New Note"], ["pin", "Pin"], ["trash", "Delete"]]
					Rectangle {
						id: tb
						required property var modelData
						required property int index
						width: 32; height: 28; radius: 14
						color: tma.containsMouse ? Theme.fill : "transparent"
						opacity: index === 0 || win.note ? 1 : 0.35
						Ico { anchors.centerIn: parent; name: tb.modelData[0]; size: 17; color: tb.index === 1 && win.note && win.note.pinned ? "#ffcc33" : Theme.text }
						MouseArea { id: tma; anchors.fill: parent; hoverEnabled: true; onClicked: tb.index === 0 ? win.add() : tb.index === 1 ? win.togglePin() : win.remove() }
					}
				}
			}
			Text { visible: !!win.note; anchors.horizontalCenter: parent.horizontalCenter; y: 44; text: win.note ? Qt.formatDateTime(new Date(win.note.at), "dddd, MMMM d, yyyy h:mm AP") : ""; color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
			Flickable {
				anchors { fill: parent; topMargin: 68; leftMargin: 22; rightMargin: 14; bottomMargin: 10 }
				clip: true; contentHeight: editor.implicitHeight
				TextEdit {
					id: editor
					width: parent.width
					visible: !!win.note
					wrapMode: TextEdit.Wrap
					color: Theme.text; selectionColor: Theme.accent
					font { family: Theme.font; pixelSize: 14 }
					property real shownId: -1
					Connections { target: win; function onCurrentChanged() { editor.shownId = win.current; editor.text = win.note ? win.note.text : "" } }
					onTextChanged: if (shownId === win.current) win.setText(text)
				}
			}
			Text { visible: !win.note; anchors.centerIn: parent; text: "Choose a note, or make a new one."; color: Theme.text2; font { family: Theme.font; pixelSize: 13 } }
		}
	}
}
