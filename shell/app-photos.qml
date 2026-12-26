//@ pragma UseQApplication
//@ pragma AppId org.wacos.Photos
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Effects
import QtMultimedia

// Photos: the Pictures folder as a library (Years, Months, All Photos), favourites, albums, media types,
// extra folders, search, a viewer with a filmstrip, editing that saves a copy, slideshow, import, export
// and delete to the Trash. The picture work is done by /usr/bin/wacos-photos.
ShellRoot {
	AppWindow {
		id: win
		title: "Photos"
		implicitWidth: 1080
		implicitHeight: 720
		minimumSize: Qt.size(700, 460)

		AppStore { id: db; name: "photos" }
		readonly property string home: Quickshell.env("HOME")
		readonly property string pictures: home + "/Pictures"
		readonly property string scratch: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/wacos-photos-" + Date.now()

		property var all: []                 // every item found: { p, t, s, w, h, k, d?, th? }
		property bool loading: true
		property string section: "library"   // library recents favorites videos screenshots recordings animated panoramas raw album:<name> folder:<path>
		property int mode: 2                 // Library only: 0 Years, 1 Months, 2 All Photos
		property string query: ""
		property var sel: ({})               // chosen paths
		property int anchor: -1
		property int cell: 150
		property string sortBy: "date"
		property bool ascending: false
		property bool square: true
		property bool names: false
		property bool askDelete: true
		property bool sidebarShown: true
		property var favorites: []
		property var albums: []              // [{ name, items: [paths] }]
		property var folders: []
		property string flash: ""
		function say(t) { flash = t; flashOff.restart() }
		Timer { id: flashOff; interval: 3200; onTriggered: win.flash = "" }

		function keep() {
			db.extra = { favorites: favorites, albums: albums, folders: folders, view: { mode: mode, cell: cell, sortBy: sortBy, ascending: ascending, square: square, names: names, askDelete: askDelete } }
			db.save()
		}
		Component.onCompleted: {
			const e = db.extra || {}, v = e.view || {}
			favorites = e.favorites || []; albums = e.albums || []; folders = e.folders || []
			if (v.mode !== undefined) mode = v.mode
			if (v.cell) cell = v.cell
			if (v.sortBy) sortBy = v.sortBy
			ascending = !!v.ascending; square = v.square !== false; names = !!v.names; askDelete = v.askDelete !== false
			scan()
		}

		// ---- Finding the pictures ----
		Process {
			id: indexer
			stdout: StdioCollector {
				onStreamFinished: {
					let list = []
					try { list = JSON.parse(text) } catch (e) {}
					win.all = list; win.loading = false
				}
			}
		}
		function scan() { indexer.command = ["wacos-photos", "index", pictures].concat(folders); indexer.running = true }
		// Looks again when a folder changes on disk.
		Process { id: watcher; command: ["sh", "-c", "command -v inotifywait >/dev/null && inotifywait -q -r -e create,delete,move,close_write \"$@\"", "sh", win.pictures].concat(win.folders); running: !win.loading; onExited: c => { if (c === 0) rescan.restart() } }
		Timer { id: rescan; interval: 900; onTriggered: win.scan() }

		// One helper run at a time, with something to do when it ends.
		Process {
			id: helper
			property var then: null
			stdout: StdioCollector { id: helperOut }
			onExited: code => { const f = then; then = null; if (f) f(code, helperOut.text) }
		}
		function run(cmd, then) { helper.then = then; helper.command = cmd; helper.running = true }
		Process { id: spawn }
		function launch(cmd) { spawn.command = cmd; spawn.startDetached() }

		// ---- What is shown ----
		readonly property var kinds: ({ videos: "video", screenshots: "screenshot", recordings: "recording", animated: "animated", panoramas: "panorama", raw: "raw" })
		function count(key) { const k = kinds[key]; let n = 0; for (const i of all) if (i.k === k) n++; return n }
		function inSection(i) {
			if (section === "library") return true
			if (section === "recents") return i.t * 1000 > Date.now() - 30 * 86400000
			if (section === "favorites") return favorites.indexOf(i.p) >= 0
			if (section.startsWith("album:")) { const a = albums.find(a => a.name === section.slice(6)); return !!a && a.items.indexOf(i.p) >= 0 }
			if (section.startsWith("folder:")) return i.p.startsWith(section.slice(7) + "/")
			return i.k === kinds[section]
		}
		function monthOf(i) { return new Date(i.t * 1000).toLocaleDateString(Qt.locale(), "MMMM yyyy") }
		readonly property var shown: {
			const q = query.trim().toLowerCase()
			let l = all.filter(i => inSection(i) && (q === "" || i.p.split("/").pop().toLowerCase().indexOf(q) >= 0 || monthOf(i).toLowerCase().indexOf(q) >= 0 || i.k.indexOf(q) >= 0))
			const byDate = section === "library" && mode < 2 && q === ""
			const key = byDate ? "date" : sortBy, up = byDate ? false : ascending
			const name = i => i.p.split("/").pop().toLowerCase()
			l.sort((a, b) => { const r = key === "name" ? name(a).localeCompare(name(b)) : key === "size" ? a.s - b.s : key === "kind" ? a.k.localeCompare(b.k) || b.t - a.t : a.t - b.t; return up ? r : -r })
			return l
		}
		readonly property string heading: section === "library" ? "Library" : section === "recents" ? "Recents" : section === "favorites" ? "Favorites" : section.startsWith("album:") ? section.slice(6) : section.startsWith("folder:") ? section.split("/").pop() : ({ videos: "Videos", screenshots: "Screenshots", recordings: "Screen Recordings", animated: "Animated", panoramas: "Panoramas", raw: "RAW" })[section]
		readonly property var picked: shown.filter(i => sel[i.p])
		function isFav(p) { return favorites.indexOf(p) >= 0 }
		function isVideo(i) { return !!i && (i.k === "video" || i.k === "recording") }
		function size(b) { return b > 1048576 ? (b / 1048576).toFixed(1) + " MB" : Math.ceil(b / 1024) + " KB" }
		function pick(index, e) {
			const s = (e && (e.modifiers & Qt.ControlModifier)) || (e && (e.modifiers & Qt.ShiftModifier) && anchor >= 0) ? Object.assign({}, sel) : {}
			if (e && (e.modifiers & Qt.ShiftModifier) && anchor >= 0) { for (let i = Math.min(anchor, index); i <= Math.max(anchor, index); i++) s[shown[i].p] = true }
			else if (e && (e.modifiers & Qt.ControlModifier)) { if (s[shown[index].p]) delete s[shown[index].p]; else s[shown[index].p] = true; anchor = index }
			else { s[shown[index].p] = true; anchor = index }
			sel = s
		}
		function toggleFav(list) {
			const on = list.some(i => !isFav(i.p)); let f = favorites.slice()
			for (const i of list) { const at = f.indexOf(i.p); if (on && at < 0) f.push(i.p); if (!on && at >= 0) f.splice(at, 1) }
			favorites = f; keep()
		}
		function addToAlbum(name, list) {
			albums = albums.map(a => a.name !== name ? a : { name: a.name, items: a.items.concat(list.map(i => i.p).filter(p => a.items.indexOf(p) < 0)) }); keep()
			say(list.length + (list.length === 1 ? " item" : " items") + " added to " + name)
		}
		function removeFromAlbum(list) { const n = section.slice(6), gone = list.map(i => i.p); albums = albums.map(a => a.name !== n ? a : { name: n, items: a.items.filter(p => gone.indexOf(p) < 0) }); sel = {}; keep() }
		function newAlbum(name, list) {
			name = name.trim(); if (name === "" || albums.some(a => a.name === name)) return false
			albums = albums.concat([{ name: name, items: (list || []).map(i => i.p) }]); keep(); section = "album:" + name; return true
		}
		function remove(list, forever) {
			if (list.length === 0) return
			const paths = list.map(i => i.p)
			run((forever ? ["rm", "-f", "--"] : ["wacos-fileop", "trash"]).concat(paths), code => {
				all = all.filter(i => paths.indexOf(i.p) < 0); sel = {}
				if (viewer.open && shown.length === 0) viewer.shut()
				say(code !== 0 ? "Some items could not be deleted" : paths.length === 1 ? (forever ? "1 item deleted" : "1 item moved to the Trash") : paths.length + (forever ? " items deleted" : " items moved to the Trash"))
			})
		}
		function askRemove(list, forever) { if (list.length === 0) return; if (askDelete || forever) { confirm.list = list; confirm.forever = !!forever; confirm.open = true } else remove(list, false) }
		function bring(paths) { run(["wacos-photos", "import", pictures + "/Imported"].concat(paths), (c, out) => { say(c === 0 ? "Imported " + out.trim() + (out.trim() === "1" ? " item" : " items") : "Couldn't import"); scan() }) }
		function exportTo(list, folder) { run(["cp", "-n", "--"].concat(list.map(i => i.p)).concat([folder + "/"]), c => say(c === 0 ? "Exported " + list.length + (list.length === 1 ? " item" : " items") : "Couldn't export")) }
		function menuFor(list) {
			if (list.length === 0) return []
			const one = list.length === 1, m = []
			if (one) m.push(["Open", () => viewer.show(shown.indexOf(list[0]), null)])
			m.push([list.every(i => isFav(i.p)) ? "Remove from Favorites" : "Favorite", () => toggleFav(list)])
			if (one && !isVideo(list[0]) && list[0].k !== "raw") { m.push(["Edit", () => { viewer.show(shown.indexOf(list[0]), null); edit.begin() }]); m.push(["Markup in Preview", () => launch(["wacos-app", "preview", list[0].p])]) }
			m.push(null)
			for (const a of albums) m.push(["Add to " + a.name, () => addToAlbum(a.name, list)])
			m.push(["New Album…", () => { albumSheet.list = list; albumSheet.open = true }])
			if (section.startsWith("album:")) m.push(["Remove from This Album", () => removeFromAlbum(list)])
			m.push(null)
			m.push(["Copy", () => launch(["sh", "-c", "printf '%s\\n' \"$@\" | sed 's|^|file://|' | wl-copy -t text/uri-list", "sh"].concat(list.map(i => i.p)))])
			m.push(["Export…", () => files.pickFolder(f => exportTo(list, f))])
			if (one) m.push(["Show in Files", () => launch(["wacos-app", "files", list[0].p])])
			m.push(null)
			m.push(["Delete", () => askRemove(list, false)])
			m.push(["Delete Immediately…", () => askRemove(list, true)])
			return m
		}

		// A thumbnail: the picture, or a still of the video, with its badges.
		component Thumb: Item {
			id: th
			property var item
			property bool fill: true
			Rectangle { anchors.fill: parent; radius: 6; color: Theme.fill; visible: pic.status !== Image.Ready }
			Ico { anchors.centerIn: parent; visible: pic.status !== Image.Ready && !!th.item; name: !th.item ? "image" : th.item.k === "raw" ? "aperture" : win.isVideo(th.item) ? "video" : "image"; size: 26; color: Theme.text2 }
			Image {
				id: pic
				anchors.fill: parent
				source: !th.item || th.item.k === "raw" ? "" : "file://" + (th.item.th || th.item.p)
				sourceSize: Qt.size(360, 360)
				fillMode: th.fill ? Image.PreserveAspectCrop : Image.PreserveAspectFit
				asynchronous: true; autoTransform: true; clip: true
				opacity: status === Image.Ready ? 1 : 0
				Behavior on opacity { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
			}
		}

		Item {
			id: root
			anchors.fill: parent
			focus: true
			readonly property int cols: Math.max(1, Math.floor((grid.width + 4) / (win.cell + 4)))
			Shortcut { sequence: "Ctrl+A"; enabled: !viewer.open; onActivated: { const s = {}; for (const i of win.shown) s[i.p] = true; win.sel = s } }
			Shortcut { sequence: "Ctrl+E"; enabled: win.picked.length === 1 || viewer.open; onActivated: { if (!viewer.open) viewer.show(win.shown.indexOf(win.picked[0]), null); edit.begin() } }
			Shortcut { sequence: "Ctrl+F"; onActivated: search.input.forceActiveFocus() }
			Shortcut { sequence: "Ctrl+="; onActivated: win.cell = Math.min(320, win.cell + 30) }
			Shortcut { sequence: "Ctrl+-"; onActivated: win.cell = Math.max(80, win.cell - 30) }
			Shortcut { sequence: "Ctrl+Shift+I"; onActivated: files.open(["jpg", "jpeg", "png", "webp", "gif", "bmp", "tif", "tiff", "heic", "avif", "mp4", "mov", "mkv", "webm"], p => win.bring([p])) }
			Keys.onPressed: e => {
				if (show.running) { show.stop(); e.accepted = true; return }
				if (viewer.open) {
					if (e.key === Qt.Key_Escape) { if (edit.active) edit.cancel(); else viewer.shut() }
					else if (edit.active) return
					else if (e.key === Qt.Key_Left) viewer.step(-1)
					else if (e.key === Qt.Key_Right) viewer.step(1)
					else if (e.key === Qt.Key_Space) { if (win.isVideo(viewer.item)) viewer.playPause(); else viewer.shut() }
					else if (e.key === Qt.Key_Delete) win.askRemove([viewer.item], !!(e.modifiers & Qt.ShiftModifier))
					else return
					e.accepted = true; return
				}
				const n = win.shown.length; if (n === 0) return
				let at = win.anchor
				if (e.key === Qt.Key_Right) at = Math.min(n - 1, at + 1)
				else if (e.key === Qt.Key_Left) at = Math.max(0, at - 1)
				else if (e.key === Qt.Key_Down) at = Math.min(n - 1, at + cols)
				else if (e.key === Qt.Key_Up) at = Math.max(0, at - cols)
				else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) && win.picked.length > 0) { viewer.show(win.shown.indexOf(win.picked[0]), null); e.accepted = true; return }
				else if (e.key === Qt.Key_Delete) { win.askRemove(win.picked, !!(e.modifiers & Qt.ShiftModifier)); e.accepted = true; return }
				else if (e.key === Qt.Key_Escape) { win.sel = {}; return }
				else return
				win.pick(Math.max(0, at), (e.modifiers & Qt.ShiftModifier) ? e : null); e.accepted = true
			}

			// ---- Sidebar ----
			Item {
				id: side
				width: 204; height: parent.height
				x: win.sidebarShown && !edit.active ? 0 : -width
				Behavior on x { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
				SidePanel {}
				component SideRow: Rectangle {
					id: sr
					property string icon: "image"
					property string label: ""
					property string key: ""
					property string tail: ""
					property var extra: null
					width: sideCol.width; height: 30; radius: 8
					color: win.section === key ? Theme.fillStrong : srm.containsMouse ? Theme.fill : "transparent"
					Behavior on color { ColorAnimation { duration: Theme.fast } }
					Ico { x: 9; anchors.verticalCenter: parent.verticalCenter; name: sr.icon; size: 16; color: Theme.accent }
					Text { x: 33; width: parent.width - 42 - tailText.width; anchors.verticalCenter: parent.verticalCenter; text: sr.label; elide: Text.ElideRight; color: Theme.text; font { family: Theme.font; pixelSize: 13 } }
					Text { id: tailText; anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter } text: sr.tail; color: Theme.text2; font { family: Theme.font; pixelSize: 11 } }
					MouseArea {
						id: srm; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton
						onClicked: e => { if (e.button === Qt.RightButton && sr.extra) { const at = mapToItem(root, e.x, e.y); menu.popup(at.x, at.y, sr.extra) } else { win.section = sr.key; win.sel = {}; win.anchor = -1; viewer.shut() } }
					}
				}
				component SideHead: Text { leftPadding: 9; topPadding: 12; bottomPadding: 3; color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold } }
				Flickable {
					anchors { fill: parent; topMargin: 50; leftMargin: 16; rightMargin: 8; bottomMargin: 16 }
					contentHeight: sideCol.height; clip: true; boundsBehavior: Flickable.StopAtBounds
					Column {
						id: sideCol
						width: parent.width; spacing: 1
						SideRow { icon: "photos"; label: "Library"; key: "library" }
						SideRow { icon: "clock"; label: "Recents"; key: "recents" }
						SideRow { icon: "heart"; label: "Favorites"; key: "favorites"; tail: win.favorites.length > 0 ? win.favorites.length : "" }
						SideHead { text: "Media Types"; visible: types.count > 0 }
						Repeater {
							id: types
							model: [["videos", "Videos", "video"], ["screenshots", "Screenshots", "camera"], ["recordings", "Screen Recordings", "record"], ["animated", "Animated", "stack"], ["panoramas", "Panoramas", "panorama"], ["raw", "RAW", "aperture"]].filter(t => win.count(t[0]) > 0)
							SideRow { required property var modelData; icon: modelData[2]; label: modelData[1]; key: modelData[0]; tail: win.count(modelData[0]) }
						}
						SideHead { text: "Albums" }
						Repeater {
							model: win.albums
							SideRow {
								required property var modelData
								icon: "album"; label: modelData.name; key: "album:" + modelData.name; tail: modelData.items.length > 0 ? modelData.items.length : ""
								extra: [["Delete Album", () => { win.albums = win.albums.filter(a => a.name !== modelData.name); if (win.section === key) win.section = "library"; win.keep() }]]
							}
						}
						SideRow { icon: "plus"; label: "New Album…"; key: "+album"; MouseArea { anchors.fill: parent; onClicked: { albumSheet.list = []; albumSheet.open = true } } }
						SideHead { text: "Folders" }
						Repeater {
							model: win.folders
							SideRow {
								required property string modelData
								icon: "folder"; label: modelData.split("/").pop(); key: "folder:" + modelData
								extra: [["Show in Files", () => win.launch(["wacos-app", "files", modelData])], ["Remove from Sidebar", () => { win.folders = win.folders.filter(f => f !== modelData); if (win.section === key) win.section = "library"; win.keep(); win.scan() }]]
							}
						}
						SideRow { icon: "plus"; label: "Add Folder…"; key: "+folder"; MouseArea { anchors.fill: parent; onClicked: files.pickFolder(f => { if (win.folders.indexOf(f) < 0 && f !== win.pictures) { win.folders = win.folders.concat([f]); win.keep(); win.scan() } win.section = "folder:" + f }) } }
					}
				}
			}

			// ---- Toolbar ----
			Item {
				id: bar
				anchors { left: parent.left; right: parent.right; leftMargin: side.x + side.width > 20 ? side.x + side.width : win.lightsWidth }
				height: 48; z: 60
				visible: !edit.active
				Row {
					x: 12; y: 8; spacing: 8
					UiGroup { UiTool { icon: "sidebar"; on: win.sidebarShown; onClicked: win.sidebarShown = !win.sidebarShown } }
					UiGroup { visible: viewer.open; UiTool { icon: "back"; onClicked: viewer.shut() } }
					UiSeg { visible: !viewer.open && win.section === "library" && win.query === ""; model: ["Years", "Months", "All Photos"]; current: win.mode; pad: 11; fontSize: 12; onPicked: i => { win.mode = i; win.keep() } }
					UiGroup {
						visible: !viewer.open
						UiTool { icon: "zoomout"; enabled: win.cell > 80; onClicked: { win.cell = Math.max(80, win.cell - 30); win.keep() } }
						UiTool { icon: "zoomin"; enabled: win.cell < 320; onClicked: { win.cell = Math.min(320, win.cell + 30); win.keep() } }
					}
				}
				Text {
					anchors.centerIn: parent; visible: bar.width > 760
					width: Math.min(implicitWidth, bar.width - 640); elide: Text.ElideMiddle
					text: win.flash !== "" ? win.flash : viewer.open && viewer.item ? viewer.item.p.split("/").pop() : win.picked.length > 1 ? win.picked.length + " selected" : win.heading
					color: Theme.text; opacity: 0.88; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold }
				}
				Row {
					anchors { right: parent.right; rightMargin: 12 } y: 8; spacing: 8
					UiGroup {
						visible: viewer.open
						UiTool { icon: "heart"; on: !!viewer.item && win.isFav(viewer.item.p); onClicked: win.toggleFav([viewer.item]) }
						UiTool { icon: "info"; on: info.shown; onClicked: info.shown = !info.shown }
						UiTool { icon: "sliders"; enabled: !!viewer.item && !win.isVideo(viewer.item) && viewer.item.k !== "raw"; onClicked: edit.begin() }
						UiTool { icon: "trash"; onClicked: win.askRemove([viewer.item], false) }
					}
					UiField { id: search; visible: !viewer.open; width: 190; height: 32; icon: "search"; hint: "Search"; onEdited: t => win.query = t }
					UiGroup {
						UiTool { icon: "play"; enabled: win.shown.length > 0; onClicked: show.start(viewer.open ? viewer.index : 0) }
						UiTool {
							icon: "dots"
							onClicked: {
								const at = mapToItem(root, 0, height + 6), s = k => () => { win.sortBy = k; win.keep() }
								menu.popup(at.x - 150, at.y, [
									["Import…", () => files.open(["jpg", "jpeg", "png", "webp", "gif", "bmp", "tif", "tiff", "heic", "avif", "mp4", "mov", "mkv", "webm"], p => win.bring([p]))],
									["Add Folder…", () => files.pickFolder(f => { if (win.folders.indexOf(f) < 0 && f !== win.pictures) { win.folders = win.folders.concat([f]); win.keep(); win.scan() } win.section = "folder:" + f })],
									["New Album…", () => { albumSheet.list = win.picked; albumSheet.open = true }], null,
									["Sort by Date", s("date"), win.sortBy === "date"], ["Sort by Name", s("name"), win.sortBy === "name"], ["Sort by Size", s("size"), win.sortBy === "size"], ["Sort by Kind", s("kind"), win.sortBy === "kind"],
									[win.ascending ? "Ascending" : "Descending", () => { win.ascending = !win.ascending; win.keep() }], null,
									["Square Photo Grid", () => { win.square = true; win.keep() }, win.square], ["Aspect Ratio Grid", () => { win.square = false; win.keep() }, !win.square],
									["Show File Names", () => { win.names = !win.names; win.keep() }, win.names], null,
									["Ask Before Moving to the Trash", () => { win.askDelete = !win.askDelete; win.keep() }, win.askDelete]])
							}
						}
					}
				}
			}

			// ---- The grid ----
			// The list is laid out in rows so that only the rows on screen exist: a heading, a year card or a line of thumbnails.
			readonly property var rows: {
				const l = win.shown, out = [], n = cols
				const lib = win.section === "library" && win.query.trim() === ""
				if (lib && win.mode === 0) {
					let y = null
					for (let i = 0; i < l.length; i++) { const yr = new Date(l[i].t * 1000).getFullYear(); if (!y || y.year !== yr) { y = { kind: "year", year: yr, from: i, n: 0 }; out.push(y) } y.n++ }
					return out
				}
				if (lib && win.mode === 1) {
					let i = 0
					while (i < l.length) {
						const m = win.monthOf(l[i]); let j = i
						while (j < l.length && win.monthOf(l[j]) === m) j++
						out.push({ kind: "head", label: m, from: i, n: j - i })
						for (let k = i; k < j; k += n) out.push({ kind: "cells", from: k, n: Math.min(n, j - k) })
						i = j
					}
					return out
				}
				for (let k = 0; k < l.length; k += n) out.push({ kind: "cells", from: k, n: Math.min(n, l.length - k) })
				return out
			}
			ListView {
				id: grid
				anchors { fill: parent; leftMargin: side.x + side.width + 14; rightMargin: 10; topMargin: 50; bottomMargin: 8 }
				clip: true; model: root.rows; boundsBehavior: Flickable.StopAtBounds
				cacheBuffer: 600
				visible: !viewer.open || viewer.t < 1
				delegate: Item {
					id: line
					required property var modelData
					width: grid.width
					height: modelData.kind === "head" ? 50 : modelData.kind === "year" ? 236 : win.cell + 4 + (win.names ? 18 : 0)
					// Month heading
					Text { visible: line.modelData.kind === "head"; x: 2; y: 18; text: line.modelData.label || ""; color: Theme.text; font { family: Theme.font; pixelSize: 19; weight: Font.Bold } }
					Text { visible: line.modelData.kind === "head"; anchors { right: parent.right; rightMargin: 8 } y: 24; text: line.modelData.n + (line.modelData.n === 1 ? " item" : " items"); color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
					// Year card
					Loader {
						active: line.modelData.kind === "year"
						width: Math.min(parent.width - 6, 900); height: 224
						sourceComponent: Rectangle {
							id: card
							radius: 22; color: Theme.fill
							scale: ym.pressed ? 0.985 : 1
							Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
							Rectangle { id: cardMask; anchors.fill: parent; radius: 22; visible: false; layer.enabled: true }
							Thumb { anchors.fill: parent; item: win.shown[line.modelData.from]; layer.enabled: true; layer.effect: MultiEffect { maskEnabled: true; maskSource: cardMask } }
							Rectangle { anchors.fill: parent; radius: 22; gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.45) } GradientStop { position: 0.5; color: "transparent" } } }
							Text { x: 20; y: 14; text: line.modelData.year; color: "#ffffff"; font { family: Theme.font; pixelSize: 30; weight: Font.Bold } }
							Text { x: 21; y: 52; text: line.modelData.n + (line.modelData.n === 1 ? " item" : " items"); color: Qt.rgba(1, 1, 1, 0.85); font { family: Theme.font; pixelSize: 12; weight: Font.Medium } }
							MouseArea { id: ym; anchors.fill: parent; onClicked: { const from = line.modelData.from; win.mode = 1; win.keep(); Qt.callLater(() => { const at = root.rows.findIndex(r => r.kind === "head" && r.from === from); if (at >= 0) grid.positionViewAtIndex(at, ListView.Beginning) }) } }
						}
					}
					// Thumbnails
					Row {
						visible: line.modelData.kind === "cells"; spacing: 4
						Repeater {
							model: line.modelData.kind === "cells" ? line.modelData.n : 0
							Item {
								id: slot
								required property int index
								readonly property int at: line.modelData.from + index
								readonly property var item: win.shown[at]
								readonly property bool chosen: !!item && !!win.sel[item.p]
								width: win.cell; height: win.cell + (win.names ? 18 : 0)
								Rectangle { width: win.cell; height: win.cell; radius: 9; color: "transparent"; border { width: slot.chosen ? 3 : 0; color: Theme.accent } z: 2 }
								Thumb {
									id: face
									x: slot.chosen ? 6 : 0; y: x; width: win.cell - 2 * x; height: width
									Behavior on x { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
									item: slot.item; fill: win.square
								}
								Ico { visible: !!slot.item && win.isFav(slot.item.p); x: face.x + 6; y: face.y + face.height - 20; name: "heart"; filled: true; size: 14; color: "#ffffff" }
								Rectangle {
									visible: !!slot.item && win.isVideo(slot.item)
									anchors { right: face.right; bottom: face.bottom; margins: 5 } height: 18; width: dur.implicitWidth + 12; radius: 9; color: Qt.rgba(0, 0, 0, 0.55)
									Text { id: dur; anchors.centerIn: parent; text: slot.item && slot.item.d ? Math.floor(slot.item.d / 60) + ":" + String(Math.floor(slot.item.d % 60)).padStart(2, "0") : "Video"; color: "#ffffff"; font { family: Theme.font; pixelSize: 10; weight: Font.DemiBold } }
								}
								Text { visible: win.names; y: win.cell + 2; width: win.cell; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideMiddle; text: slot.item ? slot.item.p.split("/").pop() : ""; color: Theme.text2; font { family: Theme.font; pixelSize: 11 } }
								MouseArea {
									anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
									onPressed: e => {
										root.forceActiveFocus()
										if (e.button === Qt.RightButton) { if (!slot.chosen) win.pick(slot.at, null); const p = mapToItem(root, e.x, e.y); menu.popup(p.x, p.y, win.menuFor(win.picked)) }
										else win.pick(slot.at, e)
									}
									onDoubleClicked: viewer.show(slot.at, face.mapToItem(viewer, 0, 0, face.width, face.height))
								}
							}
						}
					}
				}
			}
			Column {
				anchors.centerIn: grid; spacing: 8; visible: !win.loading && win.shown.length === 0
				Ico { anchors.horizontalCenter: parent.horizontalCenter; name: "photos"; size: 44; color: Theme.text2 }
				Text { anchors.horizontalCenter: parent.horizontalCenter; text: win.query !== "" ? "No results" : win.section === "library" ? "No photos here. Import some, or add them to your Pictures folder." : "Nothing here yet"; color: Theme.text2; font { family: Theme.font; pixelSize: 13 } }
			}
			Text { anchors.centerIn: grid; visible: win.loading; text: "Loading your library…"; color: Theme.text2; font { family: Theme.font; pixelSize: 13 } }

			// ---- Viewer: the picture grows out of its thumbnail ----
			Item {
				id: viewer
				anchors { fill: parent; leftMargin: edit.active ? 0 : Math.max(0, side.x + side.width); topMargin: 48 }
				property bool open: false
				property int index: -1
				property real t: 0                 // 0 = at the thumbnail, 1 = full
				property rect from: Qt.rect(0, 0, 10, 10)
				readonly property var item: index >= 0 && index < win.shown.length ? win.shown[index] : null
				visible: t > 0.001
				z: 40
				Behavior on t { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
				function show(i, cellRect) {
					if (i < 0) return
					index = i; pane.zoom = 1
					from = cellRect || Qt.rect(width * 0.06, height * 0.06, width * 0.88, height * 0.82)
					if (!open) { fromFade = !cellRect; open = true; t = 1 }
				}
				property bool fromFade: false
				function shut() { if (!open) return; if (edit.active) edit.cancel(); info.shown = false; player.stop(); open = false; fromFade = true; t = 0; root.forceActiveFocus() }
				function step(d) { const n = Math.max(0, Math.min(win.shown.length - 1, index + d)); if (n !== index) { player.stop(); index = n; pane.zoom = 1; win.sel = ({ [win.shown[n].p]: true }); win.anchor = n } }
				function playPause() { if (player.playbackState === MediaPlayer.PlayingState) player.pause(); else player.play() }
				onItemChanged: if (open && !item) shut()
				Rectangle { anchors.fill: parent; color: Theme.dark ? "#16171c" : "#f2f2f5"; opacity: viewer.t; radius: 0 }
				MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: w => w.accepted = true }
				Item {
					id: stage
					readonly property rect full: Qt.rect(0, 0, viewer.width - (edit.active ? 290 : 0), viewer.height - (edit.active ? 0 : 68))
					readonly property real k: viewer.fromFade ? 1 : viewer.t
					x: viewer.from.x + (full.x - viewer.from.x) * k; y: viewer.from.y + (full.y - viewer.from.y) * k
					width: viewer.from.width + (full.width - viewer.from.width) * k; height: viewer.from.height + (full.height - viewer.from.height) * k
					opacity: viewer.fromFade ? viewer.t : 1
					scale: viewer.fromFade ? 0.96 + 0.04 * viewer.t : 1
					Flickable {
						id: pane
						anchors { fill: parent; margins: 14 * stage.k }
						property real zoom: 1
						contentWidth: width * zoom; contentHeight: height * zoom
						clip: true; boundsBehavior: Flickable.StopAtBounds
						interactive: zoom > 1 && !edit.active
						Behavior on zoom { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
						Image {
							id: big
							width: pane.contentWidth; height: pane.contentHeight
							visible: !win.isVideo(viewer.item)
							source: !viewer.item || win.isVideo(viewer.item) || viewer.item.k === "raw" ? "" : edit.active && edit.shownFile !== "" && !before.pressed ? "file://" + edit.shownFile : "file://" + viewer.item.p
							sourceSize: Qt.size(2400, 2400)
							fillMode: Image.PreserveAspectFit; asynchronous: true; autoTransform: true; cache: false
							retainWhileLoading: true
							Thumb { anchors.fill: parent; item: viewer.item; fill: false; visible: big.status !== Image.Ready && !edit.active; z: -1 }
						}
						MouseArea {
							width: pane.contentWidth; height: pane.contentHeight; enabled: !edit.active && !win.isVideo(viewer.item)
							onDoubleClicked: pane.zoom = pane.zoom > 1 ? 1 : 2.5
							onWheel: w => { if (w.modifiers & Qt.ControlModifier) pane.zoom = Math.max(1, Math.min(6, pane.zoom * (w.angleDelta.y > 0 ? 1.2 : 0.83))); else if (pane.zoom <= 1) viewer.step(w.angleDelta.y > 0 ? -1 : 1); else w.accepted = false }
						}
					}
					// Videos play in place.
					Item {
						anchors { fill: parent; margins: 14 }
						visible: win.isVideo(viewer.item)
						MediaPlayer { id: player; source: viewer.open && win.isVideo(viewer.item) ? "file://" + viewer.item.p : ""; videoOutput: screen; audioOutput: AudioOutput {} }
						VideoOutput { id: screen; anchors.fill: parent }
						Thumb { anchors.fill: parent; item: viewer.item; fill: false; visible: player.playbackState === MediaPlayer.StoppedState }
						MouseArea { anchors.fill: parent; onClicked: viewer.playPause() }
						Rectangle {
							anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 }
							width: Math.min(460, parent.width - 40); height: 44; radius: 22; color: Qt.rgba(0.1, 0.1, 0.12, 0.72); border { width: 1; color: Qt.rgba(1, 1, 1, 0.14) }
							UiTool { x: 8; anchors.verticalCenter: parent.verticalCenter; icon: player.playbackState === MediaPlayer.PlayingState ? "pausefill" : "playfill"; onClicked: viewer.playPause() }
							UiSlider { anchors { left: parent.left; right: clockText.left; leftMargin: 46; rightMargin: 8; verticalCenter: parent.verticalCenter } from: 0; to: Math.max(1, player.duration); value: player.position; onMoved: v => player.position = v }
							Text { id: clockText; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: Math.floor(player.position / 60000) + ":" + String(Math.floor(player.position / 1000) % 60).padStart(2, "0"); color: "#ffffff"; font { family: Theme.font; pixelSize: 12 } }
						}
					}
					// Crop frame, shown on the Crop page of the editor.
					Item {
						id: cropUi
						visible: edit.active && edit.page === 2 && big.status === Image.Ready
						x: pane.x + (pane.width - big.paintedWidth) / 2; y: pane.y + (pane.height - big.paintedHeight) / 2
						width: big.paintedWidth; height: big.paintedHeight
						readonly property var c: edit.ed.crop
						function set(x, y, w, h) {
							w = Math.max(0.05, Math.min(1, w)); h = Math.max(0.05, Math.min(1, h))
							edit.change("crop", { x: Math.max(0, Math.min(1 - w, x)), y: Math.max(0, Math.min(1 - h, y)), w: w, h: h })
						}
						Rectangle { x: 0; y: 0; width: parent.width; height: cropUi.c.y * parent.height; color: Qt.rgba(0, 0, 0, 0.55) }
						Rectangle { x: 0; y: (cropUi.c.y + cropUi.c.h) * parent.height; width: parent.width; height: parent.height - y; color: Qt.rgba(0, 0, 0, 0.55) }
						Rectangle { x: 0; y: cropUi.c.y * parent.height; width: cropUi.c.x * parent.width; height: cropUi.c.h * parent.height; color: Qt.rgba(0, 0, 0, 0.55) }
						Rectangle { x: (cropUi.c.x + cropUi.c.w) * parent.width; y: cropUi.c.y * parent.height; width: parent.width - x; height: cropUi.c.h * parent.height; color: Qt.rgba(0, 0, 0, 0.55) }
						// Dragging on the picture draws a new frame.
						MouseArea {
							anchors.fill: parent
							property point start
							onPressed: e => start = Qt.point(e.x / width, e.y / height)
							onPositionChanged: e => {
								const px = Math.max(0, Math.min(1, e.x / width)), py = Math.max(0, Math.min(1, e.y / height))
								let w = Math.abs(px - start.x), h = Math.abs(py - start.y)
								if (edit.aspect > 0) h = w * width / height / edit.aspect
								cropUi.set(Math.min(px, start.x), py < start.y ? start.y - h : start.y, w, h)
							}
						}
						Rectangle {
							id: frame
							x: cropUi.c.x * parent.width; y: cropUi.c.y * parent.height; width: cropUi.c.w * parent.width; height: cropUi.c.h * parent.height
							color: "transparent"; border { width: 2; color: "#ffffff" }
							Repeater { model: 2; Rectangle { required property int index; x: frame.width * (index + 1) / 3; width: 1; height: frame.height; color: Qt.rgba(1, 1, 1, 0.4) } }
							Repeater { model: 2; Rectangle { required property int index; y: frame.height * (index + 1) / 3; height: 1; width: frame.width; color: Qt.rgba(1, 1, 1, 0.4) } }
							MouseArea {
								anchors { fill: parent; margins: 12 }
								property point last
								cursorShape: Qt.SizeAllCursor
								onPressed: e => last = mapToItem(cropUi, e.x, e.y)
								onPositionChanged: e => { const p = mapToItem(cropUi, e.x, e.y), c = cropUi.c; cropUi.set(c.x + (p.x - last.x) / cropUi.width, c.y + (p.y - last.y) / cropUi.height, c.w, c.h); last = p }
							}
							Repeater {
								model: 4
								Rectangle {
									id: knob
									required property int index
									readonly property bool atRight: index % 2 === 1
									readonly property bool atBottom: index > 1
									x: (atRight ? frame.width : 0) - 8; y: (atBottom ? frame.height : 0) - 8; width: 16; height: 16; radius: 8; color: "#ffffff"
									MouseArea {
										anchors { fill: parent; margins: -8 }
										cursorShape: knob.atRight === knob.atBottom ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
										onPositionChanged: e => {
											const p = mapToItem(cropUi, e.x, e.y), c = cropUi.c
											const px = Math.max(0, Math.min(1, p.x / cropUi.width)), py = Math.max(0, Math.min(1, p.y / cropUi.height))
											const x0 = knob.atRight ? c.x : px, x1 = knob.atRight ? px : c.x + c.w
											let y0 = knob.atBottom ? c.y : py, y1 = knob.atBottom ? py : c.y + c.h
											if (x1 - x0 < 0.05 || y1 - y0 < 0.05) return
											if (edit.aspect > 0) { const h = (x1 - x0) * cropUi.width / cropUi.height / edit.aspect; if (knob.atBottom) y1 = y0 + h; else y0 = y1 - h; if (y0 < 0 || y1 > 1) return }
											cropUi.set(x0, y0, x1 - x0, y1 - y0)
										}
									}
								}
							}
						}
					}
				}
				// Filmstrip
				ListView {
					id: strip
					visible: !edit.active
					anchors { bottom: parent.bottom; bottomMargin: 10; horizontalCenter: parent.horizontalCenter }
					width: Math.min(parent.width - 40, count * 50); height: 48
					orientation: ListView.Horizontal; spacing: 4; clip: true
					opacity: viewer.t
					model: viewer.open ? win.shown.length : 0
					currentIndex: viewer.index
					highlightMoveDuration: Theme.normal
					preferredHighlightBegin: width / 2 - 23; preferredHighlightEnd: width / 2 + 23; highlightRangeMode: ListView.ApplyRange
					delegate: Item {
						id: sc
						required property int index
						width: 46; height: 46
						Rectangle { anchors.fill: parent; radius: 7; color: "transparent"; border { width: sc.index === viewer.index ? 2 : 0; color: Theme.accent } z: 2 }
						Thumb { anchors { fill: parent; margins: sc.index === viewer.index ? 4 : 2 } item: win.shown[sc.index]; opacity: sc.index === viewer.index ? 1 : 0.7 }
						MouseArea { anchors.fill: parent; onClicked: viewer.step(sc.index - viewer.index) }
					}
				}
				// Details of the picture
				Rectangle {
					id: info
					property bool shown: false
					visible: opacity > 0.01; opacity: shown && !edit.active ? 1 : 0
					Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
					anchors { right: parent.right; rightMargin: 14 } y: 6 + (shown ? 0 : -6)
					Behavior on y { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
					width: 270; height: infoCol.height + 28; radius: 20
					color: Theme.dark ? Qt.rgba(0.16, 0.165, 0.19, 0.96) : Qt.rgba(0.97, 0.975, 0.98, 0.96); border { width: 1; color: Theme.line }
					Column {
						id: infoCol
						x: 16; y: 14; width: parent.width - 32; spacing: 6
						Text { width: parent.width; text: viewer.item ? viewer.item.p.split("/").pop() : ""; wrapMode: Text.WrapAnywhere; color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold } }
						Text { text: viewer.item ? new Date(viewer.item.t * 1000).toLocaleString(Qt.locale(), "dddd, d MMMM yyyy  h:mm AP") : ""; color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
						Rectangle { width: parent.width; height: 1; color: Theme.line }
						Repeater {
							model: !viewer.item ? [] : [["Kind", ({ photo: "Photo", video: "Video", recording: "Screen Recording", screenshot: "Screenshot", animated: "Animated picture", panorama: "Panorama", raw: "RAW photo" })[viewer.item.k]], ["Dimensions", viewer.item.w > 0 ? viewer.item.w + " × " + viewer.item.h : "Unknown"], ["Size", win.size(viewer.item.s)], ["Where", viewer.item.p.replace(/\/[^/]*$/, "").replace(win.home, "Home")]]
							Item {
								required property var modelData
								width: infoCol.width; height: Math.max(16, val.implicitHeight)
								Text { text: modelData[0]; color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
								Text { id: val; x: 86; width: parent.width - 86; text: modelData[1]; wrapMode: Text.WrapAnywhere; color: Theme.text; font { family: Theme.font; pixelSize: 12 } }
							}
						}
					}
				}
			}

			// ---- Editing: a panel of sliders; Done saves a copy beside the original ----
			Item {
				id: edit
				anchors.fill: parent
				z: 45
				property bool active: false
				property int page: 0               // 0 Adjust, 1 Filters, 2 Crop
				property real aspect: 0            // 0 = free
				readonly property var blank: ({ exposure: 0, brightness: 0, highlights: 0, shadows: 0, contrast: 0, blackpoint: 0, saturation: 0, warmth: 0, tint: 0, sharpness: 0, vignette: 0, filter: "", rot: 0, flipH: false, flipV: false, straighten: 0, crop: { x: 0, y: 0, w: 1, h: 1 } })
				property var ed: blank
				property string shownFile: ""
				property int serial: 0
				property bool again: false
				readonly property bool changed: JSON.stringify(ed) !== JSON.stringify(blank)
				visible: active
				function begin() { if (!viewer.item || win.isVideo(viewer.item) || viewer.item.k === "raw") return; ed = blank; page = 0; aspect = 0; shownFile = ""; info.shown = false; pane.zoom = 1; active = true }
				function change(k, v) { const e = Object.assign({}, ed); e[k] = v; ed = e; draw() }
				// The picture on screen is a smaller copy with the edit applied; on the Crop page it is shown whole.
				function draw() {
					if (!active) return
					if (preview.running) { again = true; return }
					const e = Object.assign({}, ed); if (page === 2) e.crop = blank.crop
					serial++
					preview.out = win.scratch + "-" + serial + ".jpg"
					preview.command = ["wacos-photos", "render", viewer.item.p, preview.out, "1500", JSON.stringify(e)]
					preview.running = true
				}
				onPageChanged: draw()
				function finish() {
					active = false
					if (shownFile !== "") win.launch(["sh", "-c", "rm -f \"$1\"-*.jpg", "sh", win.scratch])
					shownFile = ""; root.forceActiveFocus()
				}
				function cancel() { if (changed) discard.open = true; else finish() }
				function done() {
					if (!changed) { finish(); return }
					const src = viewer.item.p, dot = src.lastIndexOf("."), ext = /\.(png|webp)$/i.test(src) ? src.slice(dot) : ".jpg"
					const out = src.slice(0, dot) + " (edited " + Qt.formatDateTime(new Date(), "HHmmss") + ")" + ext
					win.say("Saving…")
					win.run(["wacos-photos", "render", src, out, "0", JSON.stringify(ed)], c => { win.say(c === 0 ? "Saved as " + out.split("/").pop() : "Couldn't save the edit"); finish(); win.scan() })
				}
				Process {
					id: preview
					property string out: ""
					onExited: code => { if (code === 0 && edit.active) edit.shownFile = out; if (edit.again) { edit.again = false; edit.draw() } }
				}
				// Top bar of the editor
				Item {
					x: win.lightsWidth; width: parent.width - x; height: 48
					UiSeg { anchors.centerIn: parent; model: ["Adjust", "Filters", "Crop"]; current: edit.page; pad: 14; fontSize: 12; onPicked: i => edit.page = i }
					Row {
						anchors { right: parent.right; rightMargin: 12 } y: 8; spacing: 8
						UiButton { id: before; text: "Before"; height: 32; readonly property bool pressed: beforeArea.pressed; MouseArea { id: beforeArea; anchors.fill: parent } }
						UiButton { text: "Revert to Original"; height: 32; enabled: edit.changed; onClicked: { edit.ed = edit.blank; edit.aspect = 0; edit.draw() } }
						UiButton { text: "Cancel"; height: 32; onClicked: edit.cancel() }
						UiButton { text: "Done"; kind: "accent"; height: 32; onClicked: edit.done() }
					}
				}
				// The panel
				Rectangle {
					id: panel
					width: 280; radius: 20
					anchors { top: parent.top; bottom: parent.bottom; topMargin: 56; bottomMargin: 10 }
					x: parent.width - (edit.active ? width + 10 : 0)
					Behavior on x { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
					color: Theme.dark ? Qt.rgba(1, 1, 1, 0.06) : Qt.rgba(1, 1, 1, 0.6); border { width: 1; color: Theme.line }
					component Knob: Item {
						id: kn
						property string label: ""
						property string key: ""
						property real from: -100
						property real to: 100
						width: panel.width - 32; height: 40
						Text { text: kn.label; color: Theme.text; font { family: Theme.font; pixelSize: 12 } }
						Text { anchors.right: parent.right; text: Math.round(edit.ed[kn.key]); color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
						UiSlider { y: 16; width: parent.width; from: kn.from; to: kn.to; neutral: 0; value: edit.ed[kn.key]; onMoved: v => edit.change(kn.key, Math.round(v)) }
					}
					component Head: Text { topPadding: 10; bottomPadding: 6; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
					Flickable {
						anchors { fill: parent; margins: 16; topMargin: 8 }
						contentHeight: [adjustCol.height, filterCol.height, cropCol.height][edit.page]; clip: true; boundsBehavior: Flickable.StopAtBounds
						Column {
							id: adjustCol
							visible: edit.page === 0; width: parent.width
							Item {
								width: parent.width; height: 40
								Head { text: "Light" }
								UiButton { anchors.right: parent.right; y: 6; height: 26; fontSize: 12; text: "Auto"; icon: "wand"; onClicked: win.run(["wacos-photos", "auto", viewer.item.p], (c, out) => { try { edit.ed = Object.assign({}, edit.ed, JSON.parse(out)); edit.draw() } catch (e) {} }) }
							}
							Knob { label: "Exposure"; key: "exposure" }
							Knob { label: "Brightness"; key: "brightness" }
							Knob { label: "Highlights"; key: "highlights" }
							Knob { label: "Shadows"; key: "shadows" }
							Knob { label: "Contrast"; key: "contrast" }
							Knob { label: "Black Point"; key: "blackpoint" }
							Head { text: "Color" }
							Knob { label: "Saturation"; key: "saturation" }
							Knob { label: "Warmth"; key: "warmth" }
							Knob { label: "Tint"; key: "tint" }
							Head { text: "Sharpness & Vignette" }
							Knob { label: "Sharpness"; key: "sharpness" }
							Knob { label: "Vignette"; key: "vignette"; from: 0 }
						}
						Grid {
							id: filterCol
							visible: edit.page === 1; columns: 2; spacing: 10; topPadding: 10
							Repeater {
								model: [["", "Original"], ["vivid", "Vivid"], ["warm", "Warm"], ["cool", "Cool"], ["mono", "Mono"], ["silver", "Silver"], ["noir", "Noir"]]
								Item {
									id: fc
									required property var modelData
									width: 119; height: 112
									Rectangle { width: 119; height: 88; radius: 14; color: "transparent"; border { width: edit.ed.filter === fc.modelData[0] ? 3 : 0; color: Theme.accent } z: 2 }
									Thumb {
										x: 5; y: 5; width: 109; height: 78; item: viewer.item
										layer.enabled: ["mono", "silver", "noir"].indexOf(fc.modelData[0]) >= 0
										layer.effect: MultiEffect { saturation: -1; contrast: fc.modelData[0] === "noir" ? 0.4 : 0; brightness: fc.modelData[0] === "silver" ? 0.12 : 0 }
									}
									Rectangle { x: 5; y: 5; width: 109; height: 78; radius: 4; visible: ["warm", "cool"].indexOf(fc.modelData[0]) >= 0; opacity: 0.22; color: ({ warm: "#ff9f0a", cool: "#0a84ff" })[fc.modelData[0]] || "transparent" }
									Text { y: 92; width: 119; horizontalAlignment: Text.AlignHCenter; text: fc.modelData[1]; color: edit.ed.filter === fc.modelData[0] ? Theme.text : Theme.text2; font { family: Theme.font; pixelSize: 12; weight: Font.Medium } }
									MouseArea { anchors.fill: parent; onClicked: edit.change("filter", fc.modelData[0]) }
								}
							}
						}
						Column {
							id: cropCol
							visible: edit.page === 2; width: parent.width; spacing: 4
							Head { text: "Aspect" }
							Flow {
								width: parent.width; spacing: 6
								Repeater {
									model: [["Original", -1], ["Free", 0], ["Square", 1], ["16:9", 16 / 9], ["4:3", 4 / 3], ["9:16", 9 / 16]]
									UiButton {
										required property var modelData
										text: modelData[0]; height: 28; fontSize: 12
										kind: (modelData[1] === -1 ? edit.aspect < 0 : edit.aspect === modelData[1]) ? "tint" : "plain"
										onClicked: {
											const a = modelData[1] === -1 ? cropUi.width / cropUi.height : modelData[1]
											edit.aspect = modelData[1] === -1 ? -1 : a
											if (a <= 0) return
											const pic = cropUi.width / cropUi.height
											const w = a >= pic ? 1 : a / pic, h = a >= pic ? pic / a : 1
											cropUi.set((1 - w) / 2, (1 - h) / 2, w, h)
										}
									}
								}
							}
							Text { topPadding: 4; text: "Or drag on the photo to crop."; color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
							Head { text: "Straighten" }
							Knob { label: "Angle"; key: "straighten"; from: -45; to: 45 }
							Head { text: "Turn" }
							Row {
								spacing: 6
								UiButton { icon: "rotate"; text: "Rotate"; height: 30; fontSize: 12; onClicked: { edit.change("rot", (edit.ed.rot + 270) % 360); edit.change("crop", edit.blank.crop) } }
								UiButton { icon: "flip"; text: "Flip"; height: 30; fontSize: 12; onClicked: edit.change("flipH", !edit.ed.flipH) }
							}
						}
					}
				}
			}

			// ---- Slideshow: slow drift and a cross-fade ----
			Rectangle {
				id: show
				anchors.fill: parent; z: 800; color: "#000000"
				property bool running: false
				property int at: 0
				property bool flip: false
				visible: opacity > 0.01; opacity: running ? 1 : 0
				Behavior on opacity { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
				function pictureFrom(i) { const n = win.shown.length; for (let k = 0; k < n; k++) { const j = (i + k) % n; if (!win.isVideo(win.shown[j]) && win.shown[j].k !== "raw") return j } return -1 }
				function start(i) { const j = pictureFrom(i); if (j < 0) return; at = j; flip = false; a.source = "file://" + win.shown[j].p; b.source = ""; running = true; a.drift.restart(); root.forceActiveFocus() }
				function stop() { running = false }
				function next() { const j = pictureFrom(at + 1); if (j < 0) return; at = j; flip = !flip; const img = flip ? b : a; img.source = "file://" + win.shown[j].p; img.drift.restart() }
				Timer { interval: 4000; repeat: true; running: show.running; onTriggered: show.next() }
				component Slide: Image {
					property alias drift: driftAnim
					anchors.fill: parent; fillMode: Image.PreserveAspectFit; asynchronous: true; autoTransform: true; sourceSize: Qt.size(2400, 2400)
					Behavior on opacity { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
					NumberAnimation on scale { id: driftAnim; from: 1; to: 1.08; duration: 5200; easing.type: Easing.OutSine }
				}
				Slide { id: a; opacity: show.flip ? 0 : 1 }
				Slide { id: b; opacity: show.flip ? 1 : 0 }
				Text { anchors { bottom: parent.bottom; bottomMargin: 18; horizontalCenter: parent.horizontalCenter } text: "Click or press Esc to end the slideshow"; color: Qt.rgba(1, 1, 1, 0.55); font { family: Theme.font; pixelSize: 12 } }
				MouseArea { anchors.fill: parent; enabled: show.running; onClicked: show.stop() }
			}

			DropArea {
				anchors.fill: parent
				onDropped: d => { if (d.hasUrls) win.bring(d.urls.map(u => decodeURIComponent(String(u).replace("file://", "")))) }
			}

			UiMenu { id: menu }
			UiFilePanel { id: files }

			UiSheet {
				id: confirm
				property var list: []
				property bool forever: false
				cardWidth: 380; cardHeight: 170
				Text { x: 20; y: 18; width: parent.width - 40; wrapMode: Text.WordWrap; text: confirm.forever ? "Delete " + (confirm.list.length === 1 ? "“" + confirm.list[0].p.split("/").pop() + "”" : confirm.list.length + " items") + " permanently?" : "Move " + (confirm.list.length === 1 ? "“" + confirm.list[0].p.split("/").pop() + "”" : confirm.list.length + " items") + " to the Trash?"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.DemiBold } }
				Text { x: 20; y: 78; width: parent.width - 40; wrapMode: Text.WordWrap; text: confirm.forever ? "You can’t undo this action." : "You can put it back from the Trash."; color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
				Row {
					anchors { right: parent.right; bottom: parent.bottom; margins: 16 } spacing: 8
					UiButton { text: "Cancel"; onClicked: confirm.close() }
					UiButton { text: "Delete"; kind: "tint"; tint: "#ff453a"; onClicked: { confirm.close(); win.remove(confirm.list, confirm.forever) } }
				}
			}
			UiSheet {
				id: discard
				cardWidth: 360; cardHeight: 150
				Text { x: 20; y: 20; width: parent.width - 40; wrapMode: Text.WordWrap; text: "Discard the changes to this photo?"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.DemiBold } }
				Row {
					anchors { right: parent.right; bottom: parent.bottom; margins: 16 } spacing: 8
					UiButton { text: "Keep Editing"; onClicked: discard.close() }
					UiButton { text: "Discard"; kind: "tint"; tint: "#ff453a"; onClicked: { discard.close(); edit.finish() } }
				}
			}
			UiSheet {
				id: albumSheet
				property var list: []
				cardWidth: 360; cardHeight: 176
				onOpenChanged: if (open) { albumName.text = ""; albumName.input.forceActiveFocus() }
				function make() { if (win.newAlbum(albumName.text, list)) close(); else win.say("Choose another name") }
				Text { x: 20; y: 18; text: "New Album"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.DemiBold } }
				Text { x: 20; y: 44; text: albumSheet.list.length > 0 ? "Name this album. " + albumSheet.list.length + (albumSheet.list.length === 1 ? " item goes in it." : " items go in it.") : "Name this album."; color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
				UiField { id: albumName; x: 20; y: 72; width: parent.width - 40; hint: "Album name"; onAccepted: albumSheet.make() }
				Row {
					anchors { right: parent.right; bottom: parent.bottom; margins: 16 } spacing: 8
					UiButton { text: "Cancel"; onClicked: albumSheet.close() }
					UiButton { text: "Create"; kind: "accent"; enabled: albumName.text.trim() !== ""; onClicked: albumSheet.make() }
				}
			}
		}
	}
}
