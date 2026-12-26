//@ pragma UseQApplication
//@ pragma AppId org.wacos.Files
import Quickshell
import Quickshell.Io
import QtQuick
import Qt.labs.folderlistmodel

// Files: favourites on the left, a toolbar with back, forward, view and search, and the folder's
// contents as icons or as a list. Double-click opens; Delete moves to the Trash.
ShellRoot {
	AppWindow {
		id: win
		readonly property string home: Quickshell.env("HOME")
		readonly property string trash: home + "/.local/share/Trash/files"
		property string path: Quickshell.env("WACOS_OPEN") || home
		property var back: []
		property var fwd: []
		property bool list: false
		property string query: ""
		property string picked: ""      // path of the selected item
		property string renaming: ""
		title: name(path)
		implicitWidth: 900
		implicitHeight: 560
		minimumSize: Qt.size(620, 380)

		function name(p) { return p === "/" ? "Computer" : p === home ? "Home" : p === trash ? "Trash" : p.split("/").pop() }
		function go(p) { if (p === path) return; back = back.concat([path]); fwd = []; path = p; picked = ""; query = "" }
		function goBack() { if (back.length === 0) return; fwd = fwd.concat([path]); path = back[back.length - 1]; back = back.slice(0, -1); picked = "" }
		function goFwd() { if (fwd.length === 0) return; back = back.concat([path]); path = fwd[fwd.length - 1]; fwd = fwd.slice(0, -1); picked = "" }
		function open(p, isDir) { if (isDir && !/\.app$/.test(p)) go(p); else Quickshell.execDetached(/\.app$/.test(p) ? ["wacos-mac", "run", p] : ["xdg-open", p]) }
		function newFolder() {
			let n = "untitled folder", i = 1
			while (names.indexOf(n) >= 0) n = "untitled folder " + (++i)
			Quickshell.execDetached(["mkdir", path + "/" + n])
		}
		function toTrash() { if (picked === "") return; Quickshell.execDetached(path === trash ? ["rm", "-r", "--", picked] : ["kioclient", "move", picked, "trash:/"]); picked = "" }
		function rename(to) {
			to = to.trim()
			if (renaming !== "" && to !== "" && to.indexOf("/") < 0 && to !== name(renaming)) Quickshell.execDetached(["mv", "-n", "--", renaming, path + "/" + to])
			renaming = ""
		}
		function size(b) { return b < 1024 ? b + " bytes" : b < 1048576 ? (b / 1024).toFixed(0) + " KB" : b < 1073741824 ? (b / 1048576).toFixed(1) + " MB" : (b / 1073741824).toFixed(2) + " GB" }
		function kind(n, isDir) {
			if (isDir) return /\.app$/.test(n) ? "Application" : "Folder"
			const e = n.indexOf(".") > 0 ? n.split(".").pop().toLowerCase() : ""
			return ({ png: "PNG image", jpg: "JPEG image", jpeg: "JPEG image", pdf: "PDF document", txt: "Plain text", md: "Markdown", dmg: "Disk image", zip: "ZIP archive", mp3: "MP3 audio", mp4: "MPEG-4 movie", exe: "Windows app", apk: "Android app" })[e] || (e === "" ? "Document" : e.toUpperCase() + " file")
		}
		function isImage(n) { return /\.(png|jpe?g|webp|gif|svg)$/i.test(n) }
		readonly property var names: { const l = []; for (let i = 0; i < model.count; i++) l.push(model.get(i, "fileName")); return l }

		FolderListModel {
			id: model
			folder: "file://" + win.path
			showDirsFirst: true
			showHidden: false
			nameFilters: win.query === "" ? [] : ["*" + win.query + "*"]
			caseSensitive: false
			sortField: FolderListModel.Name
		}

		Shortcut { sequence: "Delete"; onActivated: win.toTrash() }
		Shortcut { sequence: "Ctrl+Shift+N"; onActivated: win.newFolder() }
		Shortcut { sequence: "Alt+Left"; onActivated: win.goBack() }
		Shortcut { sequence: "Alt+Right"; onActivated: win.goFwd() }
		Shortcut { sequence: "Alt+Up"; onActivated: if (win.path !== "/") win.go(win.path.substring(0, win.path.lastIndexOf("/")) || "/") }
		Shortcut { sequence: "F2"; onActivated: win.renaming = win.picked }

		// A folder drawn from two rounded shapes, and a sheet for documents.
		component FolderArt: Item {
			id: fa
			property real s: 64
			width: s; height: s
			Rectangle { x: fa.s * 0.06; y: fa.s * 0.16; width: fa.s * 0.42; height: fa.s * 0.2; radius: fa.s * 0.07; color: "#3d9bf0" }
			Rectangle { x: fa.s * 0.06; y: fa.s * 0.24; width: fa.s * 0.88; height: fa.s * 0.6; radius: fa.s * 0.09; color: "#3d9bf0" }
			Rectangle {
				x: fa.s * 0.06; y: fa.s * 0.32; width: fa.s * 0.88; height: fa.s * 0.54; radius: fa.s * 0.09
				gradient: Gradient { GradientStop { position: 0; color: "#7cc4ff" } GradientStop { position: 1; color: "#4aa5f5" } }
			}
		}
		component SheetArt: Item {
			id: sa
			property real s: 64
			property string label: ""
			width: s; height: s
			Rectangle {
				x: sa.s * 0.2; y: sa.s * 0.08; width: sa.s * 0.6; height: sa.s * 0.8; radius: sa.s * 0.07
				color: Theme.dark ? "#e9eaee" : "#ffffff"; border { width: 1; color: Qt.rgba(0, 0, 0, 0.14) }
				Text { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: sa.s * 0.1 } text: sa.label; color: "#6b6f7a"; font { family: Theme.font; pixelSize: Math.max(7, Math.round(sa.s * 0.14)); weight: Font.Bold } }
			}
		}
		component Art: Item {
			id: art
			property real s: 64
			property string file
			property string full
			property bool dir
			width: s; height: s
			Loader {
				anchors.fill: parent
				sourceComponent: art.dir ? (/\.app$/.test(art.file) ? appArt : folderArt) : win.isImage(art.file) ? imageArt : sheetArt
			}
			Component { id: folderArt; FolderArt { s: art.s } }
			Component { id: appArt; AppIcon { size: art.s * 0.9; icon: "wacos-apps" } }
			Component { id: sheetArt; SheetArt { s: art.s; label: art.file.indexOf(".") > 0 ? art.file.split(".").pop().toUpperCase().substring(0, 4) : "" } }
			Component { id: imageArt; Item { Image { anchors { fill: parent; margins: art.s * 0.08 } source: "file://" + art.full; sourceSize: Qt.size(art.s * 2, art.s * 2); fillMode: Image.PreserveAspectFit; asynchronous: true } } }
		}

		// Sidebar
		Rectangle {
			id: sidebar
			width: 190; height: parent.height
			color: win.side
			Flickable {
				anchors { fill: parent; margins: 10 }
				contentHeight: sideCol.height; clip: true
				Column {
					id: sideCol
					width: parent.width
					spacing: 2
					Repeater {
						model: [
							{ head: "Favourites" },
							{ n: "Applications", p: win.home + "/Applications", i: "apps" }, { n: "Desktop", p: win.home + "/Desktop", i: "display" },
							{ n: "Documents", p: win.home + "/Documents", i: "doc" }, { n: "Downloads", p: win.home + "/Downloads", i: "down" },
							{ n: "Pictures", p: win.home + "/Pictures", i: "image" }, { n: "Music", p: win.home + "/Music", i: "music" },
							{ n: "Movies", p: win.home + "/Videos", i: "play" }, { n: "Home", p: win.home, i: "home" },
							{ head: "Locations" },
							{ n: "Computer", p: "/", i: "disk" }, { n: "Trash", p: win.trash, i: "trash" }
						]
						Item {
							id: row
							required property var modelData
							readonly property bool on: !modelData.head && win.path === modelData.p
							width: sideCol.width; height: modelData.head ? 26 : 30
							Text { visible: !!row.modelData.head; x: 8; anchors.bottom: parent.bottom; anchors.bottomMargin: 4; text: row.modelData.head || ""; color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold } }
							Rectangle { visible: !row.modelData.head; anchors.fill: parent; radius: 8; color: row.on ? Theme.fillStrong : sm.containsMouse ? Theme.fill : "transparent" }
							Ico { visible: !row.modelData.head; x: 8; anchors.verticalCenter: parent.verticalCenter; name: row.modelData.i || "folder"; size: 16; color: Theme.accent }
							Text { visible: !row.modelData.head; x: 32; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.n || ""; color: Theme.text; font { family: Theme.font; pixelSize: 13 } }
							MouseArea { id: sm; enabled: !row.modelData.head; anchors.fill: parent; hoverEnabled: true; onClicked: win.go(row.modelData.p) }
						}
					}
				}
			}
		}
		Rectangle { x: sidebar.width; width: 1; height: parent.height; color: win.sep }

		// Toolbar
		Item {
			id: bar
			x: sidebar.width + 1; width: parent.width - x; height: 48
			component Tool: Rectangle {
				id: tool
				property string icon
				property bool dim: false
				property bool on: false
				signal clicked()
				width: 30; height: 28; radius: 14
				color: on ? Theme.fillStrong : tma.containsMouse && !dim ? Theme.fill : "transparent"
				opacity: dim ? 0.35 : 1
				Ico { anchors.centerIn: parent; name: tool.icon; size: 16; color: Theme.text }
				MouseArea { id: tma; anchors.fill: parent; hoverEnabled: true; onClicked: if (!tool.dim) tool.clicked() }
			}
			Row {
				x: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 2
				Tool { icon: "back"; dim: win.back.length === 0; onClicked: win.goBack() }
				Tool { icon: "fwd"; dim: win.fwd.length === 0; onClicked: win.goFwd() }
			}
			Text { x: 86; anchors.verticalCenter: parent.verticalCenter; text: win.name(win.path); color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.Bold } }
			Row {
				anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
				spacing: 8
				Rectangle {
					width: 64; height: 28; radius: 14; color: Theme.fill
					Row {
						anchors.centerIn: parent
						Tool { icon: "grid"; on: !win.list; onClicked: win.list = false }
						Tool { icon: "list"; on: win.list; onClicked: win.list = true }
					}
				}
				Tool { icon: "plus"; onClicked: win.newFolder() }
				Tool { icon: "trash"; dim: win.picked === ""; onClicked: win.toTrash() }
				Rectangle {
					width: 170; height: 28; radius: 14; color: Theme.fill
					Ico { x: 9; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 14; color: Theme.text2 }
					TextInput {
						id: search
						anchors { left: parent.left; leftMargin: 30; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
						color: Theme.text; clip: true; selectByMouse: true
						font { family: Theme.font; pixelSize: 13 }
						onTextChanged: win.query = text
						Connections { target: win; function onPathChanged() { search.text = "" } }
						Text { visible: search.text === ""; text: "Search"; color: Theme.text2; font: search.font }
					}
				}
			}
			Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: win.sep }
		}

		// Contents
		Item {
			id: area
			x: sidebar.width + 1; y: bar.height; width: parent.width - x; height: parent.height - y - 26
			MouseArea { anchors.fill: parent; onClicked: { win.picked = ""; win.renaming = "" } }
			Text { visible: model.count === 0 && model.status === FolderListModel.Ready; anchors.centerIn: parent; text: win.query !== "" ? "No results" : "This folder is empty"; color: Theme.text2; font { family: Theme.font; pixelSize: 14 } }

			GridView {
				id: grid
				visible: !win.list
				anchors { fill: parent; margins: 12 }
				cellWidth: 112; cellHeight: 112
				clip: true
				model: model
				delegate: Item {
					id: cell
					required property string fileName
					required property string filePath
					required property bool fileIsDir
					readonly property bool on: win.picked === filePath
					width: 112; height: 112
					Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 2; width: 76; height: 72; radius: 10; color: cell.on ? Theme.fillStrong : "transparent" }
					Art { anchors.horizontalCenter: parent.horizontalCenter; y: 6; s: 64; file: cell.fileName; full: cell.filePath; dir: cell.fileIsDir }
					Rectangle {
						visible: win.renaming !== cell.filePath
						anchors.horizontalCenter: parent.horizontalCenter; y: 78
						width: Math.min(106, label.implicitWidth + 12); height: 18; radius: 5
						color: cell.on ? Theme.accent : "transparent"
						Text { id: label; anchors.centerIn: parent; width: Math.min(96, implicitWidth); elide: Text.ElideMiddle; text: cell.fileName; color: cell.on ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: 12 } }
					}
					MouseArea {
						anchors.fill: parent
						acceptedButtons: Qt.LeftButton
						onClicked: { win.picked = cell.filePath; win.renaming = "" }
						onDoubleClicked: win.open(cell.filePath, cell.fileIsDir)
					}
					Loader {
						active: win.renaming === cell.filePath
						anchors.horizontalCenter: parent.horizontalCenter; y: 76
						sourceComponent: Rectangle {
							width: 106; height: 22; radius: 5; color: Theme.dark ? "#1b1c20" : "#ffffff"; border { width: 2; color: Theme.accent }
							TextInput {
								anchors { fill: parent; margins: 4 }
								text: cell.fileName; color: Theme.text; clip: true; selectByMouse: true
								font { family: Theme.font; pixelSize: 12 }
								Component.onCompleted: { forceActiveFocus(); selectAll() }
								onAccepted: win.rename(text)
								Keys.onEscapePressed: win.renaming = ""
							}
						}
					}
				}
			}

			ListView {
				id: rows
				visible: win.list
				anchors.fill: parent
				clip: true
				model: model
				header: Item {
					width: rows.width; height: 26
					Text { x: 46; anchors.verticalCenter: parent.verticalCenter; text: "Name"; color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold } }
					Text { x: rows.width - 330; anchors.verticalCenter: parent.verticalCenter; text: "Date Modified"; color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold } }
					Text { x: rows.width - 190; anchors.verticalCenter: parent.verticalCenter; text: "Size"; color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold } }
					Text { x: rows.width - 110; anchors.verticalCenter: parent.verticalCenter; text: "Kind"; color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold } }
					Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: win.sep }
				}
				delegate: Rectangle {
					id: line
					required property int index
					required property string fileName
					required property string filePath
					required property bool fileIsDir
					required property var fileModified
					required property var fileSize
					readonly property bool on: win.picked === filePath
					x: 8; width: rows.width - 16; height: 26; radius: 6
					color: on ? Theme.accent : index % 2 ? Theme.fill : "transparent"
					Art { x: 10; anchors.verticalCenter: parent.verticalCenter; s: 20; file: line.fileName; full: line.filePath; dir: line.fileIsDir }
					Text { x: 38; width: rows.width - 390; elide: Text.ElideMiddle; anchors.verticalCenter: parent.verticalCenter; text: line.fileName; color: line.on ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: 13 } }
					Text { x: rows.width - 338; anchors.verticalCenter: parent.verticalCenter; text: Qt.formatDateTime(line.fileModified, "d MMM yyyy, h:mm AP"); color: line.on ? "#ffffff" : Theme.text2; font { family: Theme.font; pixelSize: 12 } }
					Text { x: rows.width - 198; anchors.verticalCenter: parent.verticalCenter; text: line.fileIsDir ? "--" : win.size(line.fileSize); color: line.on ? "#ffffff" : Theme.text2; font { family: Theme.font; pixelSize: 12 } }
					Text { x: rows.width - 118; width: 104; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: win.kind(line.fileName, line.fileIsDir); color: line.on ? "#ffffff" : Theme.text2; font { family: Theme.font; pixelSize: 12 } }
					MouseArea { anchors.fill: parent; onClicked: win.picked = line.filePath; onDoubleClicked: win.open(line.filePath, line.fileIsDir) }
				}
			}
		}

		// Path and count
		Item {
			x: sidebar.width + 1; y: parent.height - 26; width: parent.width - x; height: 26
			Rectangle { width: parent.width; height: 1; color: win.sep }
			Text { x: 14; width: parent.width - 150; elide: Text.ElideLeft; anchors.verticalCenter: parent.verticalCenter; text: win.path.replace(win.home, "Home").split("/").filter(s => s !== "").join("  ›  ") || "Computer"; color: Theme.text2; font { family: Theme.font; pixelSize: 11 } }
			Text { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: model.count + (model.count === 1 ? " item" : " items"); color: Theme.text2; font { family: Theme.font; pixelSize: 11 } }
		}
	}
}
