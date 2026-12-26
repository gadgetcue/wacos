//@ pragma UseQApplication
//@ pragma AppId org.wacos.Files
import Quickshell
import Quickshell.Io
import QtQuick
import Qt.labs.folderlistmodel

// Files, after MacDock's Finder: a sidebar of favourites, pinned folders and locations that runs
// to the top of the window, a toolbar of round buttons, tabs, icon / list / gallery views, a path
// bar that takes a typed path, Quick Look, Get Info, and the usual file commands with their keys.
ShellRoot {
	AppWindow {
		id: win
		readonly property string home: Quickshell.env("HOME")
		readonly property string trash: home + "/.local/share/Trash/files"
		// Tabs: each remembers its folder and its way back and forward.
		property var tabs: [{ path: Quickshell.env("WACOS_OPEN") || (Prefs.opt("finder-new", "home") === "last" && db.extra.last ? db.extra.last : home), back: [], fwd: [] }]
		property int tab: 0
		readonly property string path: tabs[tab].path
		property string view: db.extra.view || Prefs.opt("finder-view", "icons")      // icons, list or gallery
		property string sortBy: db.extra.sortBy || "name"   // name, kind, date or size
		property bool hidden: db.extra.hidden !== undefined ? db.extra.hidden : Prefs.opt("finder-hidden", false) === true
		property bool tabBar: false
		property string query: ""
		property var sel: []           // paths of the selected items
		property string anchor: ""     // where a Shift-click range starts
		property string renaming: ""
		property var clip: ({ paths: [], cut: false })
		property string look: ""       // item shown in Quick Look
		property string info: ""       // item shown in Get Info
		property bool typing: false    // the path bar is a text field
		property var menu: null        // { x, y, items }
		title: name(path)
		implicitWidth: 1000
		implicitHeight: 580
		minimumSize: Qt.size(680, 400)

		AppStore { id: db; name: "files" }
		function remember(key, value) { const e = Object.assign({}, db.extra); e[key] = value; db.extra = e }
		readonly property var pinned: db.extra.pinned || []
		// Lists that are not folders (Recents, a tag, a saved search): the helper fills a folder of links and it is shown like any other.
		readonly property string virt: home + "/.cache/wacos/files-virtual"
		readonly property bool virtual: path.startsWith(virt + "/")
		readonly property var tags: db.extra.tags || ({})       // path -> colour name
		readonly property var smart: db.extra.smart || []       // [{ n, root, q }]
		readonly property var tagColors: ({ Red: "#ff453a", Orange: "#ff9f0a", Yellow: "#ffd60a", Green: "#30d158", Blue: "#0a84ff", Purple: "#bf5af2", Grey: "#8e8e93" })
		function tagColor(p) { const t = tags[p]; return t ? tagColors[t] : "" }
		function setTag(list, t) { const m = Object.assign({}, tags); for (const p of list) { if (t) m[p] = t; else delete m[p] } remember("tags", m) }
		function showView(n, args) { viewProc.target = virt + "/" + n; viewProc.command = ["wacos-fileop", "view", n].concat(args); viewProc.running = true }
		property var lastSearch: null
		function saveSearch() { const f = lastSearch; if (!f) return; remember("smart", smart.filter(x => x.n !== f.q).concat([{ n: f.q, root: f.root, q: f.q }])) }
		Process { id: viewProc; property string target: ""; onExited: win.go(target) }

		function name(p) { return p === "/" ? "Computer" : p === home ? "Home" : p === trash ? "Trash" : p.split("/").pop() }
		function dirOf(p) { return p.substring(0, p.lastIndexOf("/")) || "/" }
		function setTab(i, t) { const l = tabs.slice(); l[i] = t; tabs = l }
		function go(p) {
			if (p === path) return
			const t = tabs[tab]
			setTab(tab, { path: p, back: t.back.concat([t.path]), fwd: [] }); sel = []; query = ""; typing = false
			if (p.indexOf(virt) !== 0) remember("last", p)
		}
		function goBack() { const t = tabs[tab]; if (t.back.length === 0) return; setTab(tab, { path: t.back[t.back.length - 1], back: t.back.slice(0, -1), fwd: t.fwd.concat([t.path]) }); sel = [] }
		function goFwd() { const t = tabs[tab]; if (t.fwd.length === 0) return; setTab(tab, { path: t.fwd[t.fwd.length - 1], back: t.back.concat([t.path]), fwd: t.fwd.slice(0, -1) }); sel = [] }
		function newTab(p) { tabs = tabs.concat([{ path: p, back: [], fwd: [] }]); tab = tabs.length - 1; sel = [] }
		function closeTab(i) { if (tabs.length === 1) { Qt.quit(); return } const l = tabs.slice(); l.splice(i, 1); tab = Math.min(tab > i ? tab - 1 : tab, l.length - 1); tabs = l; sel = [] }
		function isApp(p) { return /\.app$/.test(p) }
		// Settings > General > Finder.
		readonly property bool showExt: Prefs.opt("finder-ext", true) !== false
		readonly property bool showInfo: Prefs.opt("finder-info", false) === true
		function shown(n, isDir) { const i = n.lastIndexOf("."); return showExt || isDir || i <= 0 ? n : n.slice(0, i) }
		property bool askEmpty: false
		function emptyTrash() { if (Prefs.opt("finder-trash-warn", true) !== false) askEmpty = true; else op(["emptytrash"]) }
		function isArchive(p) { return /\.(zip|tar|tgz|tar\.gz|tar\.bz2|tar\.xz|tar\.zst|7z|rar)$/i.test(p) }
		// As in MacDock's Finder: opening an archive unpacks it into a folder beside it.
		function open(p, isDir) {
			if (isDir && !isApp(p)) go(p)
			else if (isArchive(p) && !virtual && Prefs.opt("finder-expand", true) !== false) op(["expand", p])
			else Quickshell.execDetached(isApp(p) ? ["wacos-mac", "run", p] : ["xdg-open", p])
		}
		function undo() { op(["undo"]) }
		function invert() { const cur = sel; sel = paths.filter(p => cur.indexOf(p) < 0) }
		function openSel() { for (const p of sel) open(p, isDirPath(p)) }
		function isDirPath(p) { for (let i = 0; i < model.count; i++) if (model.get(i, "filePath") === p) return model.get(i, "fileIsDir"); return false }
		function op(args) { Quickshell.execDetached(["wacos-fileop"].concat(args)) }
		function newFolder() {
			let n = "untitled folder", i = 1
			while (names.indexOf(n) >= 0) n = "untitled folder " + (++i)
			Quickshell.execDetached(["mkdir", path + "/" + n])
		}
		function toTrash() { if (sel.length === 0) return; op([path === trash ? "delete" : "trash"].concat(sel)); sel = [] }
		function deleteNow() { if (sel.length === 0) return; op(["delete"].concat(sel)); sel = [] }
		function copy(cut) { if (sel.length > 0) clip = { paths: sel.slice(), cut: cut } }
		function paste() { if (clip.paths.length === 0) return; op([clip.cut ? "move" : "copy", path].concat(clip.paths)); if (clip.cut) clip = { paths: [], cut: false } }
		function rename(to) {
			to = to.trim()
			if (!virtual && renaming !== "" && to !== "" && to.indexOf("/") < 0 && to !== name(renaming)) op(["rename", renaming, to])
			renaming = ""
		}
		function pin(p) { if (pinned.indexOf(p) < 0) remember("pinned", pinned.concat([p])) }
		function unpin(p) { remember("pinned", pinned.filter(x => x !== p)) }
		function pick(p, mods) {
			renaming = ""
			if (mods & Qt.ControlModifier) { sel = sel.indexOf(p) >= 0 ? sel.filter(x => x !== p) : sel.concat([p]); anchor = p; return }
			if ((mods & Qt.ShiftModifier) && anchor !== "") {
				const all = paths, a = all.indexOf(anchor), b = all.indexOf(p)
				if (a >= 0 && b >= 0) { sel = all.slice(Math.min(a, b), Math.max(a, b) + 1); return }
			}
			sel = [p]; anchor = p
		}
		function step(d) {
			const all = paths; if (all.length === 0) return
			const i = sel.length > 0 ? all.indexOf(sel[sel.length - 1]) : -1
			const n = Math.max(0, Math.min(all.length - 1, i + d))
			sel = [all[n]]; anchor = all[n]
			if (look !== "") look = all[n]
		}
		function size(b) { return b < 1024 ? b + " bytes" : b < 1048576 ? (b / 1024).toFixed(0) + " KB" : b < 1073741824 ? (b / 1048576).toFixed(1) + " MB" : (b / 1073741824).toFixed(2) + " GB" }
		function ext(n) { return n.lastIndexOf(".") > 0 ? n.split(".").pop().toLowerCase() : "" }
		function kind(n, isDir) {
			if (isDir) return isApp(n) ? "Application" : "Folder"
			const e = ext(n)
			return ({ png: "PNG image", jpg: "JPEG image", jpeg: "JPEG image", webp: "WebP image", gif: "GIF image", svg: "SVG image", pdf: "PDF document", txt: "Plain text", md: "Markdown", dmg: "Disk image", zip: "ZIP archive", mp3: "MP3 audio", mp4: "MPEG-4 movie", exe: "Windows app", apk: "Android app", json: "JSON", sh: "Shell script", py: "Python script", html: "HTML document" })[e] || (e === "" ? "Document" : e.toUpperCase() + " file")
		}
		function isImage(n) { return /\.(png|jpe?g|webp|gif|svg|bmp)$/i.test(n) }
		function isText(n) { return /\.(txt|md|json|sh|py|js|qml|c|h|cpp|rs|go|html|css|xml|ya?ml|toml|ini|conf|log|csv|desktop)$/i.test(n) }
		function itemMenu(x, y, p, isDir) {
			if (sel.indexOf(p) < 0) { sel = [p]; anchor = p }
			const many = sel.length > 1
			menu = { x: x, y: y, items: [
				["Open", () => openSel()],
				isDir && !many ? ["Open in New Tab", () => newTab(p)] : null,
				!many ? ["Quick Look", () => { look = p }] : null,
				!many ? ["Get Info", () => { info = p }] : null,
				null,
				!many ? ["Rename", () => { renaming = p }] : null,
				["Duplicate", () => op(["duplicate"].concat(sel))],
				["Make Alias", () => op(["alias"].concat(sel))],
				["Compress", () => op(["compress"].concat(sel))],
				!many && !isDir && isArchive(p) ? ["Expand", () => op(["expand", p])] : null,
				null,
				["Tags", null, sel.slice()],
				null,
				["Copy", () => copy(false)], ["Cut", () => copy(true)],
				["Copy as Pathname", () => Quickshell.execDetached(["wl-copy", sel.join("\n")])],
				isDir && !many ? [pinned.indexOf(p) >= 0 ? "Remove from Sidebar" : "Add to Sidebar", () => { if (pinned.indexOf(p) >= 0) unpin(p); else pin(p) }] : null,
				null,
				[path === trash ? "Delete Immediately" : "Move to Trash", () => toTrash()]
			].filter((it, i, l) => it !== null || (i > 0 && l[i - 1] !== null && l.slice(i).some(x => x !== null))) }
		}
		function spaceMenu(x, y) {
			menu = { x: x, y: y, items: [
				!virtual ? ["New Folder", () => newFolder()] : null,
				!virtual ? ["New File", () => op(["newfile", path])] : null,
				["Undo", () => undo()],
				["Select All", () => { sel = paths }], ["Invert Selection", () => invert()],
				["Copy Path", () => Quickshell.execDetached(["wl-copy", path])],
				path === virt + "/Search" && lastSearch ? ["Save Search as Smart Folder", () => saveSearch()] : null,
				clip.paths.length > 0 ? ["Paste " + (clip.paths.length === 1 ? "Item" : clip.paths.length + " Items"), () => paste()] : null,
				null,
				["Sort by Name", () => { sortBy = "name"; remember("sortBy", "name") }], ["Sort by Kind", () => { sortBy = "kind"; remember("sortBy", "kind") }],
				["Sort by Date Modified", () => { sortBy = "date"; remember("sortBy", "date") }], ["Sort by Size", () => { sortBy = "size"; remember("sortBy", "size") }],
				null,
				[hidden ? "Hide Hidden Files" : "Show Hidden Files", () => { hidden = !hidden; remember("hidden", hidden) }],
				["Open in Terminal", () => Quickshell.execDetached(["wacos-app", "terminal", path])],
				["Get Info", () => { info = path }],
				path === trash ? ["Empty Trash…", () => emptyTrash()] : null
			].filter((it, i, l) => it !== null || (i > 0 && l[i - 1] !== null && l.slice(i).some(x => x !== null))) }
		}
		readonly property var names: { const l = []; for (let i = 0; i < model.count; i++) l.push(model.get(i, "fileName")); return l }
		readonly property var paths: { const l = []; for (let i = 0; i < model.count; i++) l.push(model.get(i, "filePath")); return l }

		FolderListModel {
			id: model
			folder: "file://" + win.path
			showDirsFirst: Prefs.opt("finder-folders-first", true) !== false
			showHidden: win.hidden
			nameFilters: win.query === "" ? [] : ["*" + win.query + "*"]
			caseSensitive: false
			sortField: win.sortBy === "date" ? FolderListModel.Time : win.sortBy === "size" ? FolderListModel.Size : win.sortBy === "kind" ? FolderListModel.Type : FolderListModel.Name
		}

		// Drives: where they are mounted, how big and how full.
		property var drives: []
		Process {
			id: df
			running: true
			command: ["df", "-B1", "--output=target,size,avail,fstype"]
			stdout: StdioCollector {
				onStreamFinished: {
					const out = []
					for (const line of text.split("\n").slice(1)) {
						const m = line.trim().match(/^(.*\S)\s+(\d+)\s+(\d+)\s+(\S+)$/)
						if (!m || /^(tmpfs|devtmpfs|squashfs|overlay|efivarfs|iso9660|9p)$/.test(m[4])) continue
						if (m[1] === "/" || m[1].startsWith("/media/") || m[1].startsWith("/mnt/") || m[1].startsWith("/run/media/")) out.push({ p: m[1], total: Number(m[2]), free: Number(m[3]) })
					}
					if (!out.some(d => d.p === "/")) out.unshift({ p: "/" })   // a live session's root is not a drive
					win.drives = out
				}
			}
		}
		Timer { interval: 15000; repeat: true; running: true; onTriggered: df.running = true }

		// ---------- keys, the Finder set with Ctrl standing for Command ----------
		component Key: Shortcut { enabled: win.renaming === "" && !win.typing && !search.activeFocus }
		Key { sequences: ["Return", "Ctrl+O", "Ctrl+Down"]; onActivated: win.openSel() }
		Key { sequences: ["Space", "Ctrl+Y"]; onActivated: win.look = win.look !== "" ? "" : (win.sel[0] || "") }
		Key { sequence: "F2"; onActivated: if (win.sel.length === 1) win.renaming = win.sel[0] }
		Key { sequences: ["Ctrl+I", "Alt+Return"]; onActivated: win.info = win.sel[0] || win.path }
		Key { sequence: "Ctrl+Shift+N"; onActivated: win.newFolder() }
		Key { sequence: "Ctrl+D"; onActivated: if (win.sel.length > 0) win.op(["duplicate"].concat(win.sel)) }
		Key { sequence: "Ctrl+X"; onActivated: win.copy(true) }
		Key { sequence: "Ctrl+C"; onActivated: win.copy(false) }
		Key { sequence: "Ctrl+V"; onActivated: win.paste() }
		Key { sequences: ["Delete", "Ctrl+Backspace"]; onActivated: win.toTrash() }
		Key { sequence: "Shift+Delete"; onActivated: win.deleteNow() }
		Key { sequence: "Ctrl+Shift+Delete"; onActivated: win.op(["emptytrash"]) }
		Key { sequence: "Ctrl+A"; onActivated: win.sel = win.paths }
		Key { sequence: "Ctrl+Shift+A"; onActivated: win.invert() }
		Key { sequence: "Ctrl+Z"; onActivated: win.undo() }
		Key { sequence: "Ctrl+L"; onActivated: win.typing = true }
		Key { sequence: "Ctrl+Alt+N"; onActivated: win.op(["newfile", win.path]) }
		Key { sequence: "Ctrl+Alt+C"; onActivated: Quickshell.execDetached(["wl-copy", win.sel.length ? win.sel.join("\n") : win.path]) }
		Key { sequence: "Ctrl+F"; onActivated: search.forceActiveFocus() }
		Key { sequences: ["Ctrl+[", "Alt+Left"]; onActivated: win.goBack() }
		Key { sequences: ["Ctrl+]", "Alt+Right"]; onActivated: win.goFwd() }
		Key { sequences: ["Ctrl+Up", "Backspace", "Alt+Up"]; onActivated: if (win.path !== "/") win.go(win.dirOf(win.path)) }
		Key { sequences: ["Ctrl+Shift+G", "Ctrl+L"]; onActivated: win.typing = true }
		Key { sequence: "Ctrl+Shift+H"; onActivated: win.go(win.home) }
		Key { sequence: "Ctrl+Shift+D"; onActivated: win.go(win.home + "/Desktop") }
		Key { sequence: "Ctrl+Shift+O"; onActivated: win.go(win.home + "/Documents") }
		Key { sequence: "Ctrl+Shift+A"; onActivated: win.go(win.home + "/Applications") }
		Key { sequence: "Ctrl+T"; onActivated: win.newTab(win.path) }
		Key { sequence: "Ctrl+N"; onActivated: Quickshell.execDetached(["wacos-app", "files", win.home]) }
		Key { sequence: "Ctrl+W"; onActivated: win.closeTab(win.tab) }
		Key { sequence: "Ctrl+Tab"; onActivated: { win.tab = (win.tab + 1) % win.tabs.length; win.sel = [] } }
		Key { sequence: "Ctrl+Shift+T"; onActivated: win.tabBar = !win.tabBar }
		Key { sequence: "Ctrl+1"; onActivated: { win.view = "icons"; win.remember("view", "icons") } }
		Key { sequence: "Ctrl+2"; onActivated: { win.view = "list"; win.remember("view", "list") } }
		Key { sequence: "Ctrl+4"; onActivated: { win.view = "gallery"; win.remember("view", "gallery") } }
		Key { sequence: "Ctrl+Shift+."; onActivated: { win.hidden = !win.hidden; win.remember("hidden", win.hidden) } }
		Key { sequences: ["Right", "Down"]; onActivated: win.step(1) }
		Key { sequences: ["Left", "Up"]; onActivated: win.step(-1) }
		Shortcut { sequence: "Escape"; onActivated: { if (win.menu) win.menu = null; else if (win.look !== "") win.look = ""; else if (win.info !== "") win.info = ""; else if (win.typing) win.typing = false; else { win.renaming = ""; win.sel = [] } } }

		// ---------- pictures for folders, documents and images ----------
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
				Text { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: sa.s * 0.1 } text: sa.label; color: "#6b6f7a"; font { family: Theme.font; pixelSize: Math.max(6, Math.round(sa.s * 0.14)); weight: Font.Bold } }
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
				sourceComponent: art.dir ? (win.isApp(art.file) ? appArt : folderArt) : win.isImage(art.file) ? imageArt : sheetArt
			}
			Component { id: folderArt; FolderArt { s: art.s } }
			Component { id: appArt; AppIcon { size: art.s * 0.9; icon: "wacos-apps" } }
			Component { id: sheetArt; SheetArt { s: art.s; label: win.ext(art.file).toUpperCase().substring(0, 4) } }
			Component { id: imageArt; Item { Image { anchors { fill: parent; margins: art.s * 0.08 } source: "file://" + art.full; sourceSize: Qt.size(Math.max(128, art.s * 2), Math.max(128, art.s * 2)); fillMode: Image.PreserveAspectFit; asynchronous: true } } }
		}
		// A round toolbar button.
		component Tool: Rectangle {
			id: tool
			property string icon
			property bool dim: false
			property bool on: false
			property color tint: Theme.text
			signal clicked()
			width: 32; height: 32; radius: 16
			color: on ? Theme.fillStrong : tma.containsMouse && !dim ? Theme.fillStrong : Theme.fill
			opacity: dim ? 0.4 : 1
			Ico { anchors.centerIn: parent; name: tool.icon; size: 16; color: tool.tint }
			MouseArea { id: tma; anchors.fill: parent; hoverEnabled: true; onClicked: if (!tool.dim) tool.clicked() }
		}

		// ---------- sidebar, from the top edge down ----------
		Rectangle {
			id: sidebar
			width: 214; height: parent.height
			color: "transparent"
			SidePanel {}
			Flickable {
				anchors { fill: parent; leftMargin: 16; rightMargin: 8; bottomMargin: 16; topMargin: 48 }
				contentHeight: sideCol.height; clip: true
				Column {
					id: sideCol
					width: parent.width
					spacing: 2
					Repeater {
						model: {
							const on = k => Prefs.opt("finder-side-" + k, true) !== false
							let m = []
							if (on("favourites")) m.push({ head: "Favourites" })
							if (on("recents")) m.push({ n: "Recents", p: win.virt + "/Recents", i: "clock", v: ["recents"] })
							if (on("favourites")) {
								m = m.concat([
									{ n: "Home", p: win.home, i: "home" }, { n: "Applications", p: win.home + "/Applications", i: "apps" },
									{ n: "Desktop", p: win.home + "/Desktop", i: "display" }, { n: "Documents", p: win.home + "/Documents", i: "doc" },
									{ n: "Downloads", p: win.home + "/Downloads", i: "down" }, { n: "Pictures", p: win.home + "/Pictures", i: "image" },
									{ n: "Music", p: win.home + "/Music", i: "music" }, { n: "Videos", p: win.home + "/Videos", i: "play" }])
								if (win.pinned.length > 0) m = m.concat([{ head: "Pinned Folders" }], win.pinned.map(p => ({ n: win.name(p), p: p, i: "folder", pin: true })))
							}
							if (on("smart") && win.smart.length > 0) m = m.concat([{ head: "Smart Folders" }], win.smart.map(f => ({ n: f.n, p: win.virt + "/" + f.n, i: "search", v: ["find", f.root, f.q], smart: true })))
							m = m.concat([{ head: "Locations" }], win.drives.map(d => ({ n: d.p === "/" ? "Computer" : win.name(d.p), p: d.p, i: "disk", total: d.total, free: d.free })))
							if (on("trash")) m.push({ n: "Trash", p: win.trash, i: "trash" })
							if (on("tags") && Object.keys(win.tags).length > 0) m = m.concat([{ head: "Tags" }], Object.keys(win.tagColors).filter(t => Object.values(win.tags).indexOf(t) >= 0).map(t => ({ n: t, p: win.virt + "/" + t, dot: win.tagColors[t], v: ["links"].concat(Object.keys(win.tags).filter(p => win.tags[p] === t)) })))
							return m
						}
						Item {
							id: row
							required property var modelData
							readonly property bool on: !modelData.head && win.path === modelData.p
							readonly property bool drive: modelData.total !== undefined
							width: sideCol.width; height: modelData.head ? 28 : drive ? 46 : 30
							Text { visible: !!row.modelData.head; x: 8; anchors.bottom: parent.bottom; anchors.bottomMargin: 5; text: row.modelData.head || ""; color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold } }
							Rectangle { visible: !row.modelData.head; anchors.fill: parent; radius: 8; color: row.on ? Theme.accent : sm.containsMouse ? Theme.fill : "transparent" }
							Ico { visible: !row.modelData.head && !row.modelData.dot; x: 8; y: row.drive ? 8 : 7; name: row.modelData.i || "folder"; size: 16; color: row.on ? "#ffffff" : Theme.accent }
							Rectangle { visible: !!row.modelData.dot; x: 10; y: 9; width: 12; height: 12; radius: 6; color: row.modelData.dot || "transparent"; border { width: row.on ? 1 : 0; color: "#ffffff" } }
							Text { visible: !row.modelData.head; x: 32; y: row.drive ? 6 : 7; width: parent.width - 40; elide: Text.ElideRight; text: row.modelData.n || ""; color: row.on ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: 13; weight: row.on ? Font.DemiBold : Font.Normal } }
							// a drive shows how full it is and what is left
							Rectangle {
								visible: row.drive; x: 32; y: 27; width: parent.width - 44; height: 3; radius: 1.5; color: row.on ? Qt.rgba(1, 1, 1, 0.35) : Theme.fillStrong
								Rectangle { width: row.drive ? parent.width * (1 - row.modelData.free / Math.max(1, row.modelData.total)) : 0; height: 3; radius: 1.5; color: row.on ? "#ffffff" : Theme.accent }
							}
							Text { visible: row.drive; x: 32; y: 32; text: row.drive ? win.size(row.modelData.free) + " free" : ""; color: row.on ? "#ffffff" : Theme.text2; font { family: Theme.font; pixelSize: 9 } }
							MouseArea {
								id: sm; enabled: !row.modelData.head; anchors.fill: parent; hoverEnabled: true
								acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
								onClicked: e => {
									if (e.button === Qt.MiddleButton || (e.modifiers & Qt.ControlModifier)) { win.newTab(row.modelData.p); return }
									if (e.button === Qt.RightButton) {
										const at = mapToItem(overlay, e.x, e.y)
										win.menu = { x: at.x, y: at.y, items: [["Open in New Tab", () => win.newTab(row.modelData.p)]].concat(row.modelData.pin ? [["Remove from Sidebar", () => win.unpin(row.modelData.p)]] : []).concat(row.modelData.p === win.trash ? [["Empty Trash…", () => win.emptyTrash()]] : []).concat(row.modelData.smart ? [["Remove Smart Folder", () => win.remember("smart", win.smart.filter(x => x.n !== row.modelData.n))]] : []) }
										return
									}
									if (row.modelData.v) win.showView(row.modelData.n, row.modelData.v); else win.go(row.modelData.p)
								}
							}
						}
					}
				}
			}
		}

		// ---------- toolbar ----------
		Item {
			id: bar
			x: sidebar.width + 1; width: parent.width - x; height: 52
			Rectangle {
				id: nav
				x: 12; anchors.verticalCenter: parent.verticalCenter
				width: 68; height: 32; radius: 16; color: Theme.fill
				Row {
					anchors.centerIn: parent
					Repeater {
						model: [["back", win.tabs[win.tab].back.length === 0, () => win.goBack()], ["fwd", win.tabs[win.tab].fwd.length === 0, () => win.goFwd()]]
						Item {
							id: nb
							required property var modelData
							width: 32; height: 32; opacity: modelData[1] ? 0.35 : 1
							Ico { anchors.centerIn: parent; name: nb.modelData[0]; size: 16; color: Theme.text }
							MouseArea { anchors.fill: parent; onClicked: nb.modelData[2]() }
						}
					}
				}
			}
			Text { anchors { left: nav.right; leftMargin: 12; right: tools.left; rightMargin: 10; verticalCenter: parent.verticalCenter } elide: Text.ElideRight; text: win.name(win.path); color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.Bold } }
			Row {
				id: tools
				anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
				spacing: 6
				Tool { icon: "folder"; onClicked: win.newFolder() }
				Rectangle {
					width: 132; height: 32; radius: 16; color: Theme.fill
					Row {
						anchors.centerIn: parent
						Repeater {
							model: [["grid", "icons"], ["list", "list"], ["columns", "columns"], ["image", "gallery"]]
							Rectangle {
								id: vb
								required property var modelData
								width: 32; height: 28; radius: 14; color: win.view === modelData[1] ? Theme.fillStrong : "transparent"
								Ico { anchors.centerIn: parent; name: vb.modelData[0]; size: 15; color: Theme.text }
								MouseArea { anchors.fill: parent; onClicked: { win.view = vb.modelData[1]; win.remember("view", win.view) } }
							}
						}
					}
				}
				Tool { icon: "info"; onClicked: win.info = win.sel[0] || win.path }
				Tool { icon: "search"; dim: win.sel.length !== 1; onClicked: win.look = win.sel[0] }
				Tool { icon: "plus"; onClicked: win.newTab(win.path) }
				Tool { icon: "term"; onClicked: Quickshell.execDetached(["wacos-app", "terminal", win.path]) }
				Tool { icon: "focus"; on: win.hidden; onClicked: { win.hidden = !win.hidden; win.remember("hidden", win.hidden) } }
				Tool { icon: "trash"; tint: "#ff453a"; dim: win.sel.length === 0; onClicked: win.toTrash() }
				Rectangle {
					width: 150; height: 32; radius: 16; color: Theme.fill
					Ico { x: 10; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 14; color: Theme.text2 }
					TextInput {
						id: search
						anchors { left: parent.left; leftMargin: 30; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
						color: Theme.text; clip: true; selectByMouse: true
						font { family: Theme.font; pixelSize: 13 }
						onTextChanged: win.query = text
						// Return searches the folder and everything inside it; typing alone narrows the files shown here.
						onAccepted: if (text !== "") { win.lastSearch = { root: win.virtual ? win.home : win.path, q: text }; win.showView("Search", ["find", win.lastSearch.root, text]) }
						Keys.onEscapePressed: { text = ""; area.forceActiveFocus() }
						Connections { target: win; function onPathChanged() { search.text = "" } }
					}
				}
			}
		}

		// ---------- tab bar: shown with several tabs, or when asked for ----------
		Rectangle {
			id: tabsBar
			visible: win.tabs.length > 1 || win.tabBar
			x: sidebar.width + 13; y: bar.height - 2; width: parent.width - x - 12; height: visible ? 28 : 0
			radius: 14; color: Theme.fill
			Row {
				anchors.fill: parent
				Repeater {
					model: win.tabs
					Rectangle {
						id: tb
						required property var modelData
						required property int index
						width: tabsBar.width / win.tabs.length; height: 28; radius: 14
						color: index === win.tab ? Theme.fillStrong : "transparent"
						Text { anchors.centerIn: parent; width: parent.width - 44; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: win.name(tb.modelData.path); color: Theme.text; opacity: tb.index === win.tab ? 1 : 0.7; font { family: Theme.font; pixelSize: 12; weight: Font.Medium } }
						MouseArea {
							id: tbm; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton
							onClicked: e => { if (e.button === Qt.MiddleButton) win.closeTab(tb.index); else { win.tab = tb.index; win.sel = [] } }
						}
						Rectangle {
							visible: tbm.containsMouse || xm.containsMouse; x: 7; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; radius: 8; color: xm.containsMouse ? Theme.fillStrong : "transparent"
							Ico { anchors.centerIn: parent; name: "x"; size: 9; stroke: 2.2; color: Theme.text }
							MouseArea { id: xm; anchors.fill: parent; hoverEnabled: true; onClicked: win.closeTab(tb.index) }
						}
					}
				}
			}
		}

		// ---------- contents ----------
		FocusScope {
			id: area
			focus: true
			x: sidebar.width + 1; y: bar.height + (tabsBar.visible ? 30 : 0); width: parent.width - x; height: parent.height - y - 30
			MouseArea {
				anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
				onClicked: e => { area.forceActiveFocus(); win.sel = []; win.renaming = ""; if (e.button === Qt.RightButton) { const at = mapToItem(overlay, e.x, e.y); win.spaceMenu(at.x, at.y) } }
			}
			Text { visible: model.count === 0 && model.status === FolderListModel.Ready && win.view !== "columns"; anchors.centerIn: parent; text: win.query !== "" ? "No results" : "This folder is empty"; color: Theme.text2; font { family: Theme.font; pixelSize: 14 } }

			// what every item does with the pointer
			component Hit: MouseArea {
				property string p
				property bool dir
				anchors.fill: parent
				acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
				onClicked: e => {
					area.forceActiveFocus()
					if (e.button === Qt.MiddleButton) { if (dir) win.newTab(p); return }
					if (e.button === Qt.RightButton) { const at = mapToItem(overlay, e.x, e.y); win.itemMenu(at.x, at.y, p, dir); return }
					win.pick(p, e.modifiers)
				}
				onDoubleClicked: e => { if (e.button === Qt.LeftButton) { if (dir && (e.modifiers & Qt.ControlModifier)) win.newTab(p); else win.open(p, dir) } }
			}
			component NameEdit: Rectangle {
				id: ne
				property string file
				height: 22; radius: 5; color: Theme.dark ? "#1b1c20" : "#ffffff"; border { width: 2; color: Theme.accent }
				TextInput {
					anchors { fill: parent; margins: 4 }
					text: ne.file; color: Theme.text; clip: true; selectByMouse: true
					font { family: Theme.font; pixelSize: 12 }
					Component.onCompleted: { forceActiveFocus(); const dot = text.lastIndexOf("."); if (dot > 0) select(0, dot); else selectAll() }
					onAccepted: { win.rename(text); area.forceActiveFocus() }
					Keys.onEscapePressed: { win.renaming = ""; area.forceActiveFocus() }
				}
			}

			GridView {
				id: grid
				visible: win.view === "icons"
				anchors { fill: parent; margins: 12 }
				cellWidth: Math.floor(width / Math.max(1, Math.floor(width / 116))); cellHeight: 112
				clip: true
				model: model
				delegate: Item {
					id: cell
					required property string fileName
					required property string filePath
					required property bool fileIsDir
					readonly property bool on: win.sel.indexOf(filePath) >= 0
					readonly property bool cutting: win.clip.cut && win.clip.paths.indexOf(filePath) >= 0
					width: grid.cellWidth; height: 112
					opacity: cutting ? 0.45 : 1
					Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 2; width: 76; height: 72; radius: 10; color: cell.on ? Theme.fillStrong : "transparent" }
					Art { anchors.horizontalCenter: parent.horizontalCenter; y: 6; s: 64; file: cell.fileName; full: cell.filePath; dir: cell.fileIsDir }
					Rectangle {
						visible: win.renaming !== cell.filePath
						anchors.horizontalCenter: parent.horizontalCenter; y: 78
						width: Math.min(cell.width - 6, label.implicitWidth + 12); height: 18; radius: 5
						color: cell.on ? Theme.accent : "transparent"
						Text { id: label; anchors.centerIn: parent; width: Math.min(cell.width - 16, implicitWidth); elide: Text.ElideMiddle; text: win.shown(cell.fileName, cell.fileIsDir); color: cell.on ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: 12 } }
					}
					Rectangle { visible: win.tagColor(cell.filePath) !== ""; x: cell.width / 2 + 26; y: 6; width: 10; height: 10; radius: 5; color: win.tagColor(cell.filePath) || "transparent"; border { width: 1; color: Qt.rgba(0, 0, 0, 0.25) } }
					Hit { p: cell.filePath; dir: cell.fileIsDir }
					Loader {
						active: win.showInfo && cell.fileIsDir && !win.isApp(cell.fileName) && win.renaming !== cell.filePath
						anchors.horizontalCenter: parent.horizontalCenter; y: 96
						sourceComponent: Text {
							color: Theme.text2; font { family: Theme.font; pixelSize: 10 }
							Process {
								running: true; command: ["find", cell.filePath, "-mindepth", "1", "-maxdepth", "1", "!", "-name", ".*", "-printf", "."]
								stdout: StdioCollector { onStreamFinished: parent.parent.text = text.length === 1 ? "1 item" : text.length + " items" }
							}
						}
					}
					Loader { active: win.renaming === cell.filePath; anchors.horizontalCenter: parent.horizontalCenter; y: 76; sourceComponent: NameEdit { width: cell.width - 6; file: cell.fileName } }
				}
			}

			ListView {
				id: rows
				visible: win.view === "list"
				anchors.fill: parent
				clip: true
				model: model
				header: Item {
					width: rows.width; height: 26
					Repeater {
						model: [["Name", 46, "name"], ["Date Modified", rows.width - 330, "date"], ["Size", rows.width - 190, "size"], ["Kind", rows.width - 110, "kind"]]
						Text {
							required property var modelData
							x: modelData[1]; anchors.verticalCenter: parent.verticalCenter
							text: modelData[0] + (win.sortBy === modelData[2] ? "  ⌃" : ""); color: win.sortBy === modelData[2] ? Theme.text : Theme.text2
							font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold }
							MouseArea { anchors { fill: parent; margins: -5 } onClicked: { win.sortBy = parent.modelData[2]; win.remember("sortBy", win.sortBy) } }
						}
					}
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
					readonly property bool on: win.sel.indexOf(filePath) >= 0
					x: 8; width: rows.width - 16; height: 26; radius: 6
					color: on ? Theme.accent : index % 2 ? Theme.fill : "transparent"
					opacity: win.clip.cut && win.clip.paths.indexOf(filePath) >= 0 ? 0.45 : 1
					Art { x: 10; anchors.verticalCenter: parent.verticalCenter; s: 20; file: line.fileName; full: line.filePath; dir: line.fileIsDir }
					Text { visible: win.renaming !== line.filePath; x: 38; width: rows.width - 390; elide: Text.ElideMiddle; anchors.verticalCenter: parent.verticalCenter; text: win.shown(line.fileName, line.fileIsDir); color: line.on ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: 13 } }
					Text { x: rows.width - 338; anchors.verticalCenter: parent.verticalCenter; text: Qt.formatDateTime(line.fileModified, "d MMM yyyy, h:mm AP"); color: line.on ? "#ffffff" : Theme.text2; font { family: Theme.font; pixelSize: 12 } }
					Text { x: rows.width - 198; anchors.verticalCenter: parent.verticalCenter; text: line.fileIsDir ? "--" : win.size(line.fileSize); color: line.on ? "#ffffff" : Theme.text2; font { family: Theme.font; pixelSize: 12 } }
					Text { x: rows.width - 118; width: 104; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: win.kind(line.fileName, line.fileIsDir); color: line.on ? "#ffffff" : Theme.text2; font { family: Theme.font; pixelSize: 12 } }
					Rectangle { visible: win.tagColor(line.filePath) !== ""; x: rows.width - 360; anchors.verticalCenter: parent.verticalCenter; width: 9; height: 9; radius: 4.5; color: win.tagColor(line.filePath) || "transparent" }
					Hit { p: line.filePath; dir: line.fileIsDir }
					Loader { active: win.renaming === line.filePath; x: 34; y: 2; sourceComponent: NameEdit { width: rows.width - 400; file: line.fileName } }
				}
			}

			// Columns: the folders leading here side by side, each with its own list.
			Row {
				id: cols
				visible: win.view === "columns"
				anchors.fill: parent
				readonly property var chain: {
					if (win.virtual || win.path === "/") return [win.path]
					const parts = win.path.split("/").filter(s => s !== ""), out = ["/"]; let acc = ""
					for (const s of parts) { acc += "/" + s; out.push(acc) }
					const from = out.indexOf(win.home)
					return (from >= 0 ? out.slice(from) : out).slice(-3)
				}
				Repeater {
					model: cols.chain
					Item {
						id: col
						required property string modelData
						required property int index
						readonly property bool last: index === cols.chain.length - 1
						width: Math.floor(cols.width / Math.max(2, cols.chain.length)); height: cols.height
						Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: win.sep }
						FolderListModel { id: cm; folder: "file://" + col.modelData; showDirsFirst: true; showHidden: win.hidden; nameFilters: col.last && win.query !== "" ? ["*" + win.query + "*"] : []; caseSensitive: false }
						ListView {
							anchors { fill: parent; margins: 6; rightMargin: 7 }
							clip: true; model: cm
							delegate: Rectangle {
								id: ci
								required property string fileName
								required property string filePath
								required property bool fileIsDir
								readonly property bool on: col.last ? win.sel.indexOf(filePath) >= 0 : cols.chain[col.index + 1] === filePath
								width: ListView.view.width; height: 26; radius: 6
								color: on ? (col.last ? Theme.accent : Theme.fillStrong) : "transparent"
								Art { x: 6; anchors.verticalCenter: parent.verticalCenter; s: 18; file: ci.fileName; full: ci.filePath; dir: ci.fileIsDir }
								Text { x: 30; width: parent.width - 52; elide: Text.ElideMiddle; anchors.verticalCenter: parent.verticalCenter; text: win.shown(ci.fileName, ci.fileIsDir); color: ci.on && col.last ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: 13 } }
								Ico { visible: ci.fileIsDir && !win.isApp(ci.fileName); anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } name: "fwd"; size: 11; color: ci.on && col.last ? "#ffffff" : Theme.text2 }
								MouseArea {
									anchors.fill: parent
									acceptedButtons: Qt.LeftButton | Qt.RightButton
									onClicked: e => {
										area.forceActiveFocus()
										if (col.last) {
											if (e.button === Qt.RightButton) { const at = mapToItem(overlay, e.x, e.y); win.itemMenu(at.x, at.y, ci.filePath, ci.fileIsDir); return }
											if (ci.fileIsDir && !win.isApp(ci.fileName) && !(e.modifiers & (Qt.ControlModifier | Qt.ShiftModifier))) win.go(ci.filePath); else win.pick(ci.filePath, e.modifiers)
										} else if (ci.fileIsDir && !win.isApp(ci.fileName)) win.go(ci.filePath)
										else { win.go(col.modelData); win.sel = [ci.filePath] }
									}
									onDoubleClicked: if (!ci.fileIsDir || win.isApp(ci.fileName)) win.open(ci.filePath, ci.fileIsDir)
								}
							}
						}
					}
				}
			}

			// Gallery: the chosen item large, everything in a strip below.
			Item {
				visible: win.view === "gallery"
				anchors.fill: parent
				readonly property string shown: win.sel[0] || win.paths[0] || ""
				Art { visible: parent.shown !== ""; anchors.centerIn: big; s: Math.min(big.width, big.height) - 20; file: win.name(parent.shown); full: parent.shown; dir: win.isDirPath(parent.shown) }
				Item { id: big; x: 0; y: 0; width: parent.width; height: parent.height - 96 }
				Text { anchors { horizontalCenter: parent.horizontalCenter; bottom: strip.top; bottomMargin: 2 } text: win.name(parent.shown); color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
				ListView {
					id: strip
					anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8 }
					height: 64; orientation: ListView.Horizontal; spacing: 6; clip: true
					model: model
					delegate: Rectangle {
						id: thumb
						required property string fileName
						required property string filePath
						required property bool fileIsDir
						width: 60; height: 60; radius: 8
						color: win.sel.indexOf(filePath) >= 0 ? Theme.fillStrong : "transparent"
						Art { anchors.centerIn: parent; s: 50; file: thumb.fileName; full: thumb.filePath; dir: thumb.fileIsDir }
						Hit { p: thumb.filePath; dir: thumb.fileIsDir }
					}
				}
			}
		}

		// ---------- path bar: the folders leading here; click its empty part or press Ctrl+L to type a path ----------
		Item {
			id: pathBar
			visible: Prefs.opt("finder-pathbar", true) !== false || win.typing
			x: sidebar.width + 1; y: parent.height - 30; width: parent.width - x; height: 30
			Rectangle { width: parent.width; height: 1; color: win.sep }
			MouseArea { anchors.fill: parent; onClicked: win.typing = true }
			Row {
				visible: !win.typing
				x: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 2
				Repeater {
					model: { if (win.virtual) return [{ n: win.name(win.path), p: win.path }]; const parts = win.path.split("/").filter(s => s !== ""); const out = [{ n: "Computer", p: "/" }]; let acc = ""; for (const s of parts) { acc += "/" + s; out.push({ n: acc === win.home ? "Home" : s, p: acc }) } return out.slice(-5) }
					Row {
						id: crumb
						required property var modelData
						required property int index
						spacing: 2
						Text { visible: crumb.index > 0; text: "›"; color: Theme.text2; font { family: Theme.font; pixelSize: 12 } anchors.verticalCenter: parent.verticalCenter }
						Rectangle {
							width: ct.implicitWidth + 12; height: 20; radius: 10; color: cm.containsMouse ? Theme.fill : "transparent"
							Text { id: ct; anchors.centerIn: parent; text: crumb.modelData.n; color: Theme.text2; font { family: Theme.font; pixelSize: 11 } }
							MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton; onClicked: e => { if (e.button === Qt.MiddleButton) win.newTab(crumb.modelData.p); else win.go(crumb.modelData.p) } }
						}
					}
				}
			}
			Loader {
				active: win.typing
				x: 10; y: 4; width: parent.width - 150; height: 22
				sourceComponent: Rectangle {
					radius: 6; color: Theme.fill; border { width: 1; color: Theme.accent }
					TextInput {
						anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
						verticalAlignment: TextInput.AlignVCenter
						text: win.path; color: Theme.text; clip: true; selectByMouse: true
						font { family: Theme.font; pixelSize: 12 }
						Component.onCompleted: { forceActiveFocus(); selectAll() }
						onAccepted: { const t = text.trim().replace(/^~/, win.home).replace(/\/+$/, "") || "/"; win.typing = false; goCheck.target = t; goCheck.running = true }
						Keys.onEscapePressed: win.typing = false
					}
				}
			}
			// A typed path: a folder opens; a file opens its folder with the file picked.
			Process {
				id: goCheck
				property string target: ""
				command: ["sh", "-c", "[ -d \"$1\" ] && echo d || { [ -e \"$1\" ] && echo f; }", "sh", target]
				stdout: StdioCollector { onStreamFinished: { const r = text.trim(); if (r === "d") win.go(goCheck.target); else if (r === "f") { win.go(win.dirOf(goCheck.target)); win.sel = [goCheck.target] } } }
			}
			Text { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: win.sel.length > 0 ? win.sel.length + " of " + model.count + " selected" : model.count + (model.count === 1 ? " item" : " items"); color: Theme.text2; font { family: Theme.font; pixelSize: 11 } }
		}

		// ---------- things that float over the window: menu, Quick Look, Get Info ----------
		// Quick Look is its own floating panel; the arrow keys there move this window's selection too.
		// The panel grows out of the file: the compositor is told where the file was last clicked (wacos-origin),
		// then the panel is shown a moment later so that the spot has arrived.
		property point spot: Qt.point(width / 2, height / 2)
		PointHandler { parent: win.contentItem; acceptedButtons: Qt.LeftButton; onActiveChanged: if (active) win.spot = point.position }
		Timer { id: showLook; interval: 70; onTriggered: if (win.look !== "") panel.show(win.paths.length ? win.paths : [win.look], Math.max(0, win.paths.indexOf(win.look))) }
		onLookChanged: {
			if (look !== "") {
				if (panel.visible) { if (panel.file !== look) panel.show(paths.length ? paths : [look], Math.max(0, paths.indexOf(look))) }
				else if (Theme.motion) { Quickshell.execDetached(["wacos-origin", "active", "org.wacos.files", Math.round(spot.x - 36), Math.round(spot.y - 36), 72, 72]); showLook.restart() }
				else showLook.restart()
			} else if (panel.visible) panel.hide()
		}
		QuickLook {
			id: panel
			onMoved: p => { win.sel = [p]; win.anchor = p; win.look = p }
			onVisibleChanged: if (!visible) win.look = ""
			onOpenFile: p => win.open(p, win.isDirPath(p))
		}
		Item {
			id: overlay
			anchors.fill: parent
			z: 50
			MouseArea { anchors.fill: parent; visible: win.menu !== null || win.info !== ""; acceptedButtons: Qt.AllButtons; onClicked: { win.menu = null; win.info = "" } }

			// Get Info
			Rectangle {
				id: gi
				visible: win.info !== ""
				anchors.centerIn: parent
				width: 320; height: giCol.implicitHeight + 32; radius: 16
				color: Theme.dark ? Qt.rgba(0.13, 0.135, 0.155, 0.97) : Qt.rgba(0.97, 0.97, 0.98, 0.97)
				border { width: 1; color: win.sep }
				property var facts: ({})
				MouseArea { anchors.fill: parent }
				onVisibleChanged: if (visible) { facts = ({}); Qt.callLater(() => { giProc.running = true }) }
				Process {
					id: giProc
					command: ["sh", "-c", "stat -L -c '%F|%s|%y|%w|%A|%U' -- \"$1\"; du -sbL -- \"$1\" 2>/dev/null | cut -f1; [ -d \"$1\" ] && find \"$1\" -mindepth 1 -maxdepth 1 2>/dev/null | wc -l", "sh", win.info]
					stdout: StdioCollector {
						onStreamFinished: {
							const l = text.split("\n"), s = (l[0] || "").split("|")
							gi.facts = { dir: s[0] === "directory", modified: (s[2] || "").substring(0, 16), created: s[3] && s[3] !== "-" ? s[3].substring(0, 16) : "", mode: s[4] || "", owner: s[5] || "", bytes: Number(l[1] || s[1] || 0), count: l[2] || "" }
						}
					}
				}
				Column {
					id: giCol
					x: 16; y: 16; width: parent.width - 32; spacing: 8
					Row {
						spacing: 12
						Art { s: 56; file: win.name(win.info); full: win.info; dir: gi.facts.dir === true }
						Column {
							anchors.verticalCenter: parent.verticalCenter; spacing: 2
							Text { width: giCol.width - 70; elide: Text.ElideMiddle; text: win.name(win.info); color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.Bold } }
							Text { text: win.size(gi.facts.bytes || 0); color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
						}
					}
					Rectangle { width: parent.width; height: 1; color: win.sep }
					Repeater {
						model: [["Kind", win.kind(win.name(win.info), gi.facts.dir === true)], ["Where", win.dirOf(win.info).replace(win.home, "Home")],
							["Contains", gi.facts.dir ? gi.facts.count + " items" : ""], ["Created", gi.facts.created || ""], ["Modified", gi.facts.modified || ""],
							["Owner", gi.facts.owner || ""], ["Permissions", gi.facts.mode || ""]].filter(r => r[1] !== "")
						Item {
							required property var modelData
							width: giCol.width; height: 18
							Text { width: 86; horizontalAlignment: Text.AlignRight; text: parent.modelData[0] + ":"; color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
							Text { x: 94; width: parent.width - 94; elide: Text.ElideMiddle; text: parent.modelData[1]; color: Theme.text; font { family: Theme.font; pixelSize: 12 } }
						}
					}
				}
			}

			// Right-click menu
			Rectangle {
				id: pop
				visible: win.menu !== null
				x: win.menu ? Math.min(win.menu.x, overlay.width - width - 8) : 0
				y: win.menu ? Math.min(win.menu.y, overlay.height - height - 8) : 0
				width: 210; height: popCol.implicitHeight + 10; radius: 10
				color: Theme.dark ? Qt.rgba(0.15, 0.155, 0.18, 0.98) : Qt.rgba(0.98, 0.98, 0.99, 0.98)
				border { width: 1; color: win.sep }
				Column {
					id: popCol
					x: 5; y: 5; width: parent.width - 10
					Repeater {
						model: win.menu ? win.menu.items : []
						Item {
							id: mi
							required property var modelData
							readonly property bool tagRow: !!modelData && modelData.length === 3
							width: popCol.width; height: modelData ? (tagRow ? 30 : 24) : 9
							Rectangle { visible: !mi.modelData; anchors.centerIn: parent; width: parent.width - 16; height: 1; color: win.sep }
							Rectangle { visible: !!mi.modelData && !mi.tagRow && mm.containsMouse; anchors.fill: parent; radius: 6; color: Theme.accent }
							Row {
								visible: mi.tagRow; x: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 8
								Repeater {
									model: mi.tagRow ? ["None"].concat(Object.keys(win.tagColors)) : []
									Rectangle {
										id: tdot
										required property string modelData
										width: 16; height: 16; radius: 8
										color: modelData === "None" ? "transparent" : win.tagColors[modelData]
										border { width: modelData === "None" ? 1.5 : 0; color: Theme.text2 }
										scale: tdm.containsMouse ? 1.2 : 1
										MouseArea { id: tdm; anchors { fill: parent; margins: -3 } hoverEnabled: true; onClicked: { const list = mi.modelData[2], t = tdot.modelData === "None" ? "" : tdot.modelData; win.setTag(list, t); win.menu = null } }
									}
								}
							}
							Text { visible: !!mi.modelData && !mi.tagRow; x: 10; anchors.verticalCenter: parent.verticalCenter; text: mi.modelData ? mi.modelData[0] : ""; color: mm.containsMouse ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: 13 } }
							MouseArea { id: mm; enabled: !!mi.modelData && !mi.tagRow; anchors.fill: parent; hoverEnabled: true; onClicked: { const run = mi.modelData[1]; win.menu = null; run() } }
						}
					}
				}
			}
		}
		// "Warn before emptying the Trash".
		Rectangle {
			visible: win.askEmpty; anchors.fill: parent; color: "#55000000"; z: 100
			MouseArea { anchors.fill: parent; onClicked: win.askEmpty = false }
			Rectangle {
				anchors.centerIn: parent; width: 280; height: askCol.implicitHeight + 36; radius: 20
				color: Theme.dark ? "#2c2c2e" : "#f5f5f7"; border { width: 1; color: Theme.line }
				MouseArea { anchors.fill: parent }
				Column {
					id: askCol; anchors.centerIn: parent; width: parent.width - 36; spacing: 12
					Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; text: "Are you sure you want to permanently erase the items in the Trash?"; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
					Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "You can’t undo this action."; color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
					Row {
						anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
						Repeater {
							model: ["Cancel", "Empty Trash"]
							Rectangle {
								id: ab
								required property string modelData
								required property int index
								width: 118; height: 30; radius: 15
								color: index === 1 ? "#ff453a" : Theme.fillStrong
								scale: am.pressed ? 0.96 : 1
								Text { anchors.centerIn: parent; text: ab.modelData; color: ab.index === 1 ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: 13 } }
								MouseArea { id: am; anchors.fill: parent; onClicked: { win.askEmpty = false; if (ab.index === 1) win.op(["emptytrash"]) } }
							}
						}
					}
				}
			}
		}
	}
}
