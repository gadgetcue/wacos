import QtQuick
import Quickshell
import Qt.labs.folderlistmodel

// Open and Save panel, as a sheet over the window: places on the left, the folder's contents on the right.
// Fill the window with it, then call open(endings, done) or save(name, endings, done); done gets the path.
Item {
	id: root
	anchors.fill: parent
	z: 850
	property bool saving: false
	property var endings: []          // file endings offered, without the dot; the first is added to a saved name that has none
	property var done: null
	property string folder: home
	readonly property string home: Quickshell.env("HOME")
	readonly property var places: [["Desktop", "display"], ["Documents", "doc"], ["Downloads", "down"], ["Pictures", "image"], ["Music", "music"], ["Home", "home"]]
	property bool folders: false     // choosing a folder instead of a file
	function pickFolder(then) { folders = true; saving = false; endings = []; done = then; chosen = ""; sheet.open = true }
	function open(types, then) { folders = false; saving = false; endings = types || []; done = then; chosen = ""; sheet.open = true }
	function save(name, types, then) { folders = false; saving = true; endings = types || []; done = then; chosen = ""; nameField.text = name; kind = 0; sheet.open = true; nameField.input.forceActiveFocus(); nameField.input.selectAll() }
	property string chosen: ""
	property int kind: 0
	function finish(path) { sheet.open = false; if (done) done(path) }
	function accept() {
		if (folders) finish(chosen !== "" ? chosen : folder)
		else if (saving) {
			let n = nameField.text.trim(); if (n === "") return
			if (endings.length > 0 && !new RegExp("\\.(" + endings.join("|") + ")$", "i").test(n)) n += "." + endings[kind]
			finish(folder + "/" + n)
		} else if (chosen !== "") finish(chosen)
	}
	UiSheet {
		id: sheet
		cardWidth: 620; cardHeight: 440
		Keys.onReturnPressed: root.accept()
		Text { x: 20; y: 16; text: root.folders ? "Choose Folder" : root.saving ? "Save" : "Open"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.DemiBold } }
		Row {
			visible: root.saving
			x: 110; y: 12; spacing: 8
			Text { text: "Save As:"; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter; font { family: Theme.font; pixelSize: 13 } }
			UiField { id: nameField; width: 250; onAccepted: root.accept() }
			UiSeg { visible: root.endings.length > 1; model: root.endings.map(e => "." + e); pad: 8; fontSize: 11; current: root.kind; onPicked: i => root.kind = i; anchors.verticalCenter: parent.verticalCenter }
		}
		// places
		Column {
			x: 12; y: 56; width: 140; spacing: 2
			Repeater {
				model: root.places
				Rectangle {
					id: place
					required property var modelData
					readonly property string path: modelData[0] === "Home" ? root.home : root.home + "/" + modelData[0]
					width: 140; height: 28; radius: 8
					color: root.folder === path ? Theme.fillStrong : pm.containsMouse ? Theme.fill : "transparent"
					Ico { x: 8; anchors.verticalCenter: parent.verticalCenter; name: place.modelData[1]; size: 15; color: Theme.accent }
					Text { x: 30; anchors.verticalCenter: parent.verticalCenter; text: place.modelData[0]; color: Theme.text; font { family: Theme.font; pixelSize: 13 } }
					MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: { root.folder = place.path; root.chosen = "" } }
				}
			}
		}
		Rectangle { x: 160; y: 52; width: 1; height: parent.height - 112; color: Theme.line }
		// where we are
		Row {
			x: 172; y: 54; spacing: 6
			UiButton { round: true; height: 26; icon: "back"; kind: "ghost"; enabled: root.folder !== "/"; onClicked: { root.folder = root.folder.replace(/\/[^/]*$/, "") || "/"; root.chosen = "" } }
			Text { anchors.verticalCenter: parent.verticalCenter; text: root.folder === root.home ? "Home" : root.folder.split("/").pop() || "/"; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
		}
		FolderListModel {
			id: model
			folder: "file://" + root.folder
			showDirsFirst: true; showHidden: false; sortField: FolderListModel.Name
			nameFilters: root.endings.length > 0 && !root.saving ? root.endings.map(e => "*." + e).concat(root.endings.map(e => "*." + e.toUpperCase())) : ["*"]
		}
		ListView {
			id: list
			x: 168; y: 86; width: parent.width - 180; height: parent.height - 150
			clip: true; model: model
			delegate: Rectangle {
				id: row
				required property string fileName
				required property string filePath
				required property bool fileIsDir
				width: list.width; height: 28; radius: 8
				color: root.chosen === filePath ? Theme.accent : rm.containsMouse ? Theme.fill : "transparent"
				opacity: root.saving && !fileIsDir ? 0.5 : 1
				Ico { x: 8; anchors.verticalCenter: parent.verticalCenter; name: row.fileIsDir ? "folder" : "doc"; size: 15; color: root.chosen === row.filePath ? "#ffffff" : row.fileIsDir ? Theme.accent : Theme.text2 }
				Text { x: 30; width: parent.width - 40; elide: Text.ElideMiddle; anchors.verticalCenter: parent.verticalCenter; text: row.fileName; color: root.chosen === row.filePath ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: 13 } }
				MouseArea {
					id: rm
					anchors.fill: parent; hoverEnabled: true
					onClicked: { if (row.fileIsDir) root.chosen = row.filePath; else if (root.saving) nameField.text = row.fileName; else root.chosen = row.filePath }
					onDoubleClicked: { if (row.fileIsDir) { root.folder = row.filePath; root.chosen = "" } else if (!root.saving) root.finish(row.filePath) }
				}
			}
			Text { visible: list.count === 0; anchors.centerIn: parent; text: "Nothing here"; color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
		}
		Row {
			anchors { right: parent.right; bottom: parent.bottom; margins: 14 } spacing: 8
			UiButton { text: "Cancel"; onClicked: sheet.open = false }
			UiButton { text: root.folders ? "Choose" : root.saving ? "Save" : "Open"; kind: "accent"; enabled: root.folders || (root.saving ? nameField.text.trim() !== "" : (root.chosen !== "")); onClicked: { if (!root.folders && !root.saving && root.chosen !== "" && model.isFolder(model.indexOf("file://" + root.chosen))) { root.folder = root.chosen; root.chosen = "" } else root.accept() } }
		}
	}
}
