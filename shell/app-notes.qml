//@ pragma UseQApplication
//@ pragma AppId org.wacos.Notes
import "lib/Paths.js" as Paths
import "lib/Tags.js" as Tags
import Quickshell
import Quickshell.Io
import QtQuick
import Qt.labs.folderlistmodel
import WacOS.Notes

// Notes, after MacDock's Notes app (mac-dock/NotesApp.cs, NotesFormat.cs, NotesShare.cs): folders and tags on the
// floating sidebar, the notes of a folder grouped by day in the middle, the open note on the right under a toolbar
// of glass capsules. The note's formatting is done by the WacOS.Notes helper (tools/notesdoc).
// Tables, pictures, attached files (kept in ~/.local/share/wacos/notes-files) and links are the helper's too.
// Quick notes come in through /usr/bin/wacos-note; the Stickies app's notes show in a folder of their own.
// A note is { id, folder ("" = the Notes folder), text, fmt, at, pinned }; deleted ones wait 30 days in extra.trash.
ShellRoot {
	AppWindow {
		id: win
		title: "Notes"
		implicitWidth: 1100
		implicitHeight: 620
		minimumSize: Qt.size(990, 500)

		readonly property int sideW: 232
		readonly property int listW: 236
		readonly property int barH: 52
		readonly property color chosen: Theme.dark ? "#785e18" : "#ffdd82"   // the open note's row, as in MacDock
		readonly property color folderInk: "#eba500"
		readonly property color popFill: Theme.dark ? Qt.rgba(0.15, 0.155, 0.18, 1) : Qt.rgba(0.98, 0.98, 0.99, 1)
		readonly property string home: Quickshell.env("HOME")

		AppStore { id: db; name: "notes" }
		property var notes: []      // the notes, newest change wins; see load()
		property var meta: ({})     // { folders, trash, current }
		NoteDoc { id: doc; document: editor.textDocument; store: win.data + "/notes-files"; dark: Theme.dark; pageWidth: editor.width }
		readonly property string data: (Quickshell.env("XDG_DATA_HOME") || (home + "/.local/share")) + "/wacos"
		// The Stickies app's notes ({ items: [{ id, text, tint, at, ... }] }, its file): shown as a folder, and their
		// text can be changed here. Only the edited note's text and time are touched; Stickies watches the file.
		FileView {
			id: stickFile
			path: win.data + "/stickies.json"
			blockLoading: true; printErrors: false; watchChanges: true
			onFileChanged: reload()
			JsonAdapter { id: stickData; property var items: []; property var extra: ({}) }
		}
		readonly property var stickies: (stickData.items || []).map((s, i) => ({ id: -(Number(String(s.id).replace(/\D/g, "")) || 1000 + i), sid: s.id, text: s.text || "", fmt: "", at: s.at || 0, tint: s.tint || "#ffd60a", pinned: false, folder: "" }))
		readonly property bool inSticky: folder === "sticky"
		readonly property bool rich: editable && !inSticky   // a sticky holds plain text only
		property var drag: null          // a note being dragged to a folder: { id, title, x, y, key }
		property bool picking: false     // the sheet for choosing a file to attach

		// ---------- the notes ----------
		readonly property var userFolders: meta.folders || notes.map(n => n.folder || "").filter((f, i, l) => f !== "" && l.indexOf(f) === i)
		readonly property var trash: meta.trash || []
		readonly property var tags: {
			const found = {}
			for (const n of notes) for (const t of Tags.of(n.text)) found[t] = true
			return Object.keys(found).sort()
		}
		property string folder: "all"   // all, loose (the Notes folder), deleted, f:<folder name>, or a #tag
		property string query: ""
		property real current: -1        // id of the open note
		property real fresh: -1          // a note just made: it goes away again if left empty
		property real zoom: 1            // the page only, for as long as the window is open
		property bool formatOpen: false
		property var menu: null          // { x, y, items: [[label, run] or null for a rule] }
		property var sheet: null         // { title, message, field, ok, danger, where, ext, run, cancel }
		property int tick: 0             // moves when the cursor or the format under it changes
		property bool quiet: false       // the page is being filled, not edited
		// The open note as the page was filled from it: only a change made here is written back, and a change
		// made elsewhere (the Stickies app, a widget) refills a page that has none.
		property string shownText: ""
		property string shownFmt: ""
		property string shownSource: ""
		property real lastWrite: 0
		function refreshOpen() {
			if (current === -1) return
			if (!note) { current = -1; openFirst(); return }
			if ((note.text || "") !== shownSource && doc.text() === shownText) open(current)
		}
		onStickiesChanged: if (inSticky) Qt.callLater(refreshOpen)

		readonly property bool inTrash: folder === "deleted"
		readonly property var note: (inTrash ? trash : inSticky ? stickies : notes).find(n => n.id === current) || null
		readonly property bool editable: note !== null && !inTrash

		function matches(n) {
			if (query !== "" && (n.text || "").toLowerCase().indexOf(query.toLowerCase()) < 0) return false
			if (folder === "all" || folder === "deleted" || folder === "sticky") return true
			if (folder === "loose") return (n.folder || "") === ""
			if (folder.charAt(0) === "#") return Tags.of(n.text).indexOf(folder) >= 0
			return "f:" + n.folder === folder
		}
		readonly property var shown: inTrash ? trash.filter(matches).sort((a, b) => b.deleted - a.deleted)
			: (inSticky ? stickies : notes).filter(matches).sort((a, b) => (b.pinned ? 1 : 0) - (a.pinned ? 1 : 0) || b.at - a.at)
		function group(n) {
			if (n.pinned) return "Pinned"
			const day = 86400000, today = new Date(); today.setHours(0, 0, 0, 0)
			const d = new Date(n.at); d.setHours(0, 0, 0, 0)
			const days = Math.round((today - d) / day)
			return days <= 0 ? "Today" : days <= 1 ? "Yesterday" : days <= 7 ? "Previous 7 Days" : days <= 30 ? "Previous 30 Days" : String(d.getFullYear())
		}
		// The list's rows: a heading where the day group changes, then its notes.
		readonly property var rows: {
			const out = []; let g = null
			for (const n of shown) {
				if (!inTrash && group(n) !== g) { g = group(n); out.push({ head: g }) }
				out.push({ n: n })
			}
			return out
		}
		function lines(n) { return (n.text || "").replace(/\ufffc/g, "").split(/[\n\u2028]/).map(l => l.trim()).filter(l => l !== "") }
		function titleOf(n) { const l = lines(n); return l.length > 0 ? l[0] : "New Note" }
		function restOf(n) { const l = lines(n); return l.length > 1 ? l[1] : "No additional text" }
		function when(ms) {
			const d = new Date(ms)
			return d.toDateString() === new Date().toDateString() ? Qt.formatTime(d, "h:mm AP") : Qt.formatDate(d, "dd/MM/yy")
		}
		function count(key) {
			if (key === "deleted") return trash.length
			if (key === "sticky") return stickies.length
			return notes.filter(n => key === "all" || (key === "loose" ? (n.folder || "") === "" : "f:" + n.folder === key)).length
		}
		function setItems(fn) { const list = notes.slice(); fn(list); dirty = true; notes = list; lastWrite = Date.now(); db.items = list }
		function setExtra(key, value, soft) { const e = Object.assign({}, meta); e[key] = value; if (!soft) dirty = true; meta = e; db.extra = e }
		function patch(id, change) { setItems(l => { const i = l.findIndex(n => n.id === id); if (i >= 0) l[i] = Object.assign({}, l[i], change) }) }

		// Writes the page back to its note. The date moves only when something was really changed.
		function flush() {
			saveTimer.stop()
			if (!editable || quiet) return
			const t = doc.text(), f = doc.format(), n = note
			if (t === shownText && (inSticky || f === shownFmt)) return
			shownText = t; shownFmt = f; shownSource = t
			if (inSticky) {
				if (n.text === t) return
				const l = (stickData.items || []).slice(), i = l.findIndex(s => s.id === n.sid)
				if (i < 0) return
				l[i] = Object.assign({}, l[i], { text: t, at: Date.now() })
				stickData.items = l; stickFile.writeAdapter()
				return
			}
			if (n.text === t && (n.fmt || "") === f) return
			patch(n.id, n.text === t && t === "" ? { fmt: f } : { text: t, fmt: f, at: Date.now() })
		}
		function open(id) {
			flush()
			if (fresh >= 0 && fresh !== id) {
				const gone = fresh; fresh = -1
				const n = notes.find(x => x.id === gone)
				if (n && (n.text || "").trim() === "") setItems(l => { const i = l.findIndex(x => x.id === gone); if (i >= 0) l.splice(i, 1) })
			}
			formatOpen = false
			quiet = true
			current = id
			const n = note
			editor.text = ""
			doc.load(n ? n.text || "" : "", n ? n.fmt || "" : "", n !== null && id === fresh)
			editor.cursorPosition = 0
			page.contentY = 0
			shownText = doc.text(); shownFmt = doc.format(); shownSource = n ? n.text || "" : ""
			quiet = false
			if (n && !inTrash && !inSticky && meta.current !== id) setExtra("current", id, true)   // soft: remembering the open note is no reason to stop reading the file
		}
		function openFirst() { open(shown.length > 0 ? shown[0].id : -1) }
		function pick(f) {
			flush(); folder = f
			if (!shown.some(n => n.id === current)) openFirst(); else open(current)
		}
		function add() {
			flush()
			if (folder === "deleted" || folder === "sticky" || folder.charAt(0) === "#") folder = "all"
			search.text = ""
			const id = Date.now()
			setItems(l => l.push({ id: id, folder: folder.substring(0, 2) === "f:" ? folder.substring(2) : "", text: "", fmt: "", at: id, pinned: false }))
			fresh = id
			open(id)
			editor.forceActiveFocus()
		}
		// No question asked: the note can be brought back from Recently Deleted, as on the Mac.
		function remove() {
			if (!rich) return
			flush()
			const n = note; fresh = -1
			setItems(l => { const i = l.findIndex(x => x.id === n.id); if (i >= 0) l.splice(i, 1) })
			if ((n.text || "").trim() !== "") setExtra("trash", trash.concat([Object.assign({}, n, { deleted: Date.now(), pinned: false })]))
			current = -1; openFirst()
		}
		function recover(id) {
			const n = trash.find(x => x.id === id); if (!n) return
			const back = Object.assign({}, n); delete back.deleted
			if (back.folder && userFolders.indexOf(back.folder) < 0) back.folder = ""
			setExtra("trash", trash.filter(x => x.id !== id))
			setItems(l => l.push(back))
			folder = "all"; open(id)
		}
		// Notes that go for good take their pictures and files with them, unless another note still shows them.
		function forget(gone) {
			const others = notes.concat(trash).filter(n => gone.indexOf(n) < 0).map(n => n.fmt || "")
			for (const n of gone) if ((n.fmt || "").indexOf('"i"') >= 0) doc.discard(n.fmt, others)
		}
		function purge(id) { forget(trash.filter(x => x.id === id)); setExtra("trash", trash.filter(x => x.id !== id)); current = -1; openFirst() }
		function togglePin(id) { flush(); const n = notes.find(x => x.id === id); if (n) patch(id, { pinned: !n.pinned }) }
		function move(id, to) { flush(); patch(id, { folder: to }); if (!shown.some(n => n.id === current)) openFirst() }
		function duplicate(id) {
			flush()
			const n = notes.find(x => x.id === id); if (!n) return
			const copy = Object.assign({}, n, { id: Date.now(), at: Date.now(), pinned: false })
			setItems(l => l.push(copy)); open(copy.id)
		}
		function okName(name) { return name !== "" && userFolders.indexOf(name) < 0 }
		function newFolder() {
			sheet = { title: "New Folder", message: "", field: "New Folder", ok: "Create", run: name => { if (!okName(name)) return; setExtra("folders", userFolders.concat([name])); pick("f:" + name) } }
		}
		function renameFolder(from) {
			sheet = { title: "Rename Folder", message: "", field: from, ok: "Rename", run: to => {
				if (!okName(to)) return
				flush()
				setItems(l => { for (let i = 0; i < l.length; i++) if (l[i].folder === from) l[i] = Object.assign({}, l[i], { folder: to }) })
				setExtra("folders", userFolders.map(f => f === from ? to : f)); pick("f:" + to)
			} }
		}
		function removeFolder(name) {
			flush()
			setItems(l => { for (let i = 0; i < l.length; i++) if (l[i].folder === name) l[i] = Object.assign({}, l[i], { folder: "" }) })
			setExtra("folders", userFolders.filter(f => f !== name)); pick("all")
		}
		function tell(title, message) { sheet = { title: title, message: message || "", ok: "OK", single: true, run: () => {} } }

		// ---------- menus ----------
		function moveMenu(x, y, id) {
			const n = notes.find(v => v.id === id); if (!n) return
			menu = { x: x, y: y, items: [""].concat(userFolders).map(to => [to === "" ? "Notes" : to, (n.folder || "") === to ? null : () => move(id, to)]) }
		}
		function noteMenu(x, y, n) {
			if (inTrash) {
				menu = { x: x, y: y, items: [
					["Recover", () => recover(n.id)],
					["Delete Immediately", () => { sheet = { title: "Delete this note forever?", message: "This cannot be undone.", ok: "Delete", danger: true, run: () => purge(n.id) } }]
				] }
				return
			}
			if (inSticky) {
				menu = { x: x, y: y, items: [
					["Copy Text", (n.text || "") === "" ? null : () => doc.copy(n.text)],
					["Share…", () => shareMenu(x, y)],
					null,
					["Open Stickies", () => Quickshell.execDetached(["wacos-app", "stickies"])]
				] }
				return
			}
			menu = { x: x, y: y, items: [
				[n.pinned ? "Unpin Note" : "Pin Note", () => togglePin(n.id)],
				["Move to…", () => moveMenu(x, y, n.id)],
				["Duplicate", () => duplicate(n.id)],
				["Copy Text", (n.text || "") === "" ? null : () => doc.copy(doc.plainOf(n.text, n.fmt || ""))],
				["Share…", () => shareMenu(x, y)],
				null,
				["Delete", () => remove()]
			] }
		}
		function folderMenu(x, y, name) {
			menu = { x: x, y: y, items: [["Rename Folder…", () => renameFolder(name)], ["Delete Folder (keeps its notes)", () => removeFolder(name)]] }
		}
		function trashMenu(x, y) {
			menu = { x: x, y: y, items: [["Delete All…", trash.length === 0 ? null : () => { sheet = { title: "Delete all " + trash.length + " notes forever?", message: "This cannot be undone.", ok: "Delete All", danger: true, run: () => { forget(trash); setExtra("trash", []); current = -1; openFirst() } } }]] }
		}

		// ---------- sharing: the whole note, or the selected text. Nothing is sent by Notes itself. ----------
		function fileName(max) {
			let name = doc.title().replace(/[\\\/:*?"<>|\x00-\x1f]/g, " ").trim().replace(/^\.+/, "")
			if (name.length > max) name = name.substring(0, max).trim()
			return name === "" ? "Note" : name
		}
		function shareMenu(x, y) {
			if (!editable) return
			flush()
			const part = doc.hasSelection(), some = doc.plain(part).trim() !== "", links = doc.links(part)
			const row = (label, run) => [label, some ? run : null]
			menu = { x: x, y: y, items: [
				row(part ? "Copy Selection" : "Copy Note", () => doc.copy(doc.plain(part))),
				links.length > 0 ? row(links.length === 1 ? "Copy Link" : "Copy Links", () => doc.copy(links.join("\n"))) : undefined,
				null,
				row("Mail", () => mail(part)),
				row("Share as File…", () => shareFile(part)),
				null,
				row("Export as Markdown…", () => exportAs("md", part)),
				row("Export as Plain Text…", () => exportAs("txt", part)),
				row("Export as PDF…", () => exportAs("pdf", part)),
				row("Print…", () => printNote(part))
			].filter(it => it !== undefined) }
		}
		function mail(part) {
			const body = doc.plain(part), url = "mailto:?subject=" + encodeURIComponent(doc.title().substring(0, 150)) + "&body="
			const tooLong = url.length + encodeURIComponent(body).length > 1900   // mail links have a length limit
			if (tooLong) doc.copy(body)
			Quickshell.execDetached(["xdg-open", tooLong ? url : url + encodeURIComponent(body)])
			if (tooLong) tell("Note copied", "It is too long for a mail link. Paste it into the draft.")
		}
		// A text file of the note in a folder of its own, shown in Files so that it can be sent from there.
		function shareFile(part) {
			const dir = (Quickshell.env("XDG_CACHE_HOME") || home + "/.cache") + "/wacos/share", path = dir + "/" + fileName(60) + ".txt"
			worker.then = ok => { if (ok && doc.saveText(path, doc.plain(part))) Quickshell.execDetached(["wacos-app", "files", dir]); else tell("Couldn't share this note") }
			worker.exec(["mkdir", "-p", dir])
		}
		function exportAs(ext, part) {
			sheet = { title: "Export as " + ({ md: "Markdown", txt: "Plain Text", pdf: "PDF" })[ext], message: "", field: fileName(80), ok: "Export", where: "Documents", ext: ext, run: (name, where) => {
				name = name.replace(/[\/\x00-\x1f]/g, " ").trim(); if (name === "") name = "Note"
				const dir = home + "/" + where, path = dir + "/" + name + "." + ext
				worker.then = ok => {
					const done = ok && (ext === "pdf" ? doc.savePdf(path, part) : doc.saveText(path, ext === "md" ? doc.markdown(part) : doc.plain(part) + "\n"))
					if (done) sheet = { title: "Exported to " + where, message: name + "." + ext, ok: "OK", other: "Show in Files", run: () => {}, alt: () => Quickshell.execDetached(["wacos-app", "files", dir]) }
					else tell("Couldn't export this note", "The file could not be written to " + where + ".")
				}
				worker.exec(["mkdir", "-p", dir])
			} }
		}
		function printNote(part) {
			const path = "/tmp/wacos-note-" + Date.now() + ".pdf"
			if (!doc.savePdf(path, part)) { tell("Couldn't print this note"); return }
			worker.then = ok => { if (!ok) tell("No printer is set up", "Add a printer in Settings, or use Export as PDF.") }
			worker.exec(["sh", "-c", "command -v lp >/dev/null && lpstat -d 2>/dev/null | grep -q ': ' && lp -t \"$2\" \"$1\"", "sh", path, doc.title()])
		}
		Process {
			id: worker
			property var then: null
			onExited: code => { const f = then; then = null; if (f) f(code === 0) }
		}

		// ---------- formatting ----------
		function on(name) { tick; return doc.isOn(name) }
		// ---------- tables, pictures and files, links, quick notes ----------
		function table(name) {
			if (!rich) return
			const p = doc.tableCommand(name)
			if (p >= 0) editor.cursorPosition = p
			editor.forceActiveFocus()
		}
		function tableItems() {
			return [["Add Row Below", () => table("addRow")], ["Add Column After", () => table("addColumn")], null,
				["Delete Row", () => table("deleteRow")], ["Delete Column", () => table("deleteColumn")], ["Delete Table", () => table("deleteTable")]]
		}
		function attach(path) {
			if (!rich) return
			if (!doc.attach(path)) tell("Couldn't attach this file", "It may be missing, unreadable or larger than 200 MB.")
			editor.forceActiveFocus()
		}
		function pageMenu(x, y) {
			if (!rich) return
			const inside = doc.inTable()
			menu = { x: x, y: y, items: (inside ? tableItems().concat([null]) : []).concat([
				["Attach File…", () => { picking = true }],
				["Add Table", inside ? null : () => table("insert")]
			]) }
		}
		function launch(target) { Quickshell.execDetached(["xdg-open", target]) }
		// Quick notes (from the Island, Control Centre, widgets, Stickies: `wacos-note add`) wait in a folder as text files.
		function takeInbox() {
			const got = doc.takeInbox(data + "/notes-inbox")
			if (got.length === 0) return
			flush()
			if (userFolders.indexOf("Quick Notes") < 0) setExtra("folders", userFolders.concat(["Quick Notes"]))
			let id = Date.now()
			setItems(l => { for (const t of got) l.push({ id: id++, folder: "Quick Notes", text: t, fmt: "", at: id, pinned: false }) })
		}
		UiFolder {
			path: win.data + "/notes-inbox"
			nameFilters: ["*.txt"]; showDirs: false
			onCountChanged: if (count > 0) inboxTimer.restart()
		}
		Timer { id: inboxTimer; interval: 1600; onTriggered: win.takeInbox() }

		function format(name) {
			if (!rich) return
			doc.command(name)
			editor.forceActiveFocus()
		}
		Connections {
			target: doc
			function onStateChanged() { win.tick++ }
			function onEdited() { if (!win.quiet && !doc.loading && win.editable) saveTimer.restart() }
		}
		Timer { id: saveTimer; interval: 400; onTriggered: win.flush() }
		// The saved file can arrive a moment after the window, and reads of it lag behind writes, so the window
		// works on its own copy: filled from the file until the first change here, written back on every change.
		property bool dirty: false
		// After that, only notes written elsewhere since our own last write (a widget's) are taken in.
		function merge() {
			const list = notes.slice(); let changed = false
			for (const n of JSON.parse(JSON.stringify(db.items || []))) {
				if (!(n.at > lastWrite) || trash.some(t => t.id === n.id)) continue
				const i = list.findIndex(x => x.id === n.id)
				if (i < 0) list.push(n)
				else if (JSON.stringify(list[i]) !== JSON.stringify(n)) list[i] = n
				else continue
				changed = true
			}
			if (!changed) return
			notes = list
			refreshOpen()
		}
		function load() {
			if (dirty) { merge(); return }
			notes = JSON.parse(JSON.stringify(db.items || []))
			meta = JSON.parse(JSON.stringify(db.extra || {}))
			if (current !== -1 || notes.length === 0) return
			const last = notes.find(n => n.id === meta.current)
			if (last) open(last.id); else openFirst()
		}
		Component.onCompleted: Qt.callLater(load)
		Connections {
			target: db
			function onItemsChanged() { Qt.callLater(win.load) }
			function onExtraChanged() { Qt.callLater(win.load) }
		}
		// Notes deleted more than 30 days ago go for good, as on the Mac.
		Timer {
			interval: 1500; running: true
			onTriggered: { const old = Date.now() - 30 * 86400000; if (win.trash.some(n => n.deleted < old)) { win.forget(win.trash.filter(n => n.deleted < old)); win.setExtra("trash", win.trash.filter(n => n.deleted >= old)) }; win.takeInbox() }
		}
		onClosed: flush()

		component Key: Shortcut { enabled: win.sheet === null }
		Key { sequence: "Ctrl+N"; onActivated: win.add() }
		Key { sequence: "Ctrl+F"; onActivated: { search.forceActiveFocus(); search.selectAll() } }
		Key { sequence: "Ctrl+W"; onActivated: { win.flush(); win.closeNow() } }
		Key { sequence: "Ctrl+B"; onActivated: win.format("bold") }
		Key { sequence: "Ctrl+I"; onActivated: win.format("italic") }
		Key { sequence: "Ctrl+U"; onActivated: win.format("underline") }
		Key { sequence: "Ctrl+Shift+X"; onActivated: win.format("strike") }
		Key { sequence: "Ctrl+Shift+T"; onActivated: win.format("title") }
		Key { sequence: "Ctrl+Shift+H"; onActivated: win.format("heading") }
		Key { sequence: "Ctrl+Shift+J"; onActivated: win.format("subheading") }
		Key { sequence: "Ctrl+Shift+B"; onActivated: win.format("body") }
		Key { sequence: "Ctrl+Shift+M"; onActivated: win.format("mono") }
		Key { sequence: "Ctrl+Shift+L"; onActivated: win.format("check") }
		Key { sequence: "Ctrl+]"; onActivated: win.format("indent") }
		Key { sequence: "Ctrl+["; onActivated: win.format("outdent") }
		Key { sequences: ["Ctrl+=", "Ctrl++"]; onActivated: win.zoom = Math.min(2.5, win.zoom + 0.25) }
		Key { sequence: "Ctrl+-"; onActivated: win.zoom = Math.max(0.75, win.zoom - 0.25) }
		Key { sequence: "Ctrl+0"; onActivated: win.zoom = 1 }
		Shortcut {
			sequence: "Escape"
			enabled: win.menu !== null || win.formatOpen || win.sheet !== null || win.picking || search.activeFocus
			onActivated: {
				if (win.sheet !== null) { const s = win.sheet; win.sheet = null; if (s.cancel) s.cancel() }
				else if (win.picking) win.picking = false
				else if (win.menu !== null) win.menu = null
				else if (win.formatOpen) win.formatOpen = false
				else { search.text = ""; editor.forceActiveFocus() }
			}
		}

		// ---------- sidebar: folders, tags, New Folder ----------
		Item {
			id: side
			width: win.sideW; height: parent.height
			SidePanel {}
			Flickable {
				anchors { fill: parent; topMargin: 48; bottomMargin: 54 }
				contentHeight: sideCol.height; clip: true
				Column {
					id: sideCol
					width: parent.width
					Repeater {
						model: [{ key: "all", n: "All Notes" }, { key: "loose", n: "Notes" }]
							.concat(win.userFolders.map(f => ({ key: "f:" + f, n: f, own: true })))
							.concat(win.stickies.length > 0 ? [{ key: "sticky", n: "Sticky Notes", icon: "sticky" }] : [])
							.concat([{ key: "deleted", n: "Recently Deleted", icon: "trash" }])
							.concat(win.tags.length > 0 ? [{ head: "Tags" }] : [])
							.concat(win.tags.map(t => ({ key: t, n: t, tag: true })))
						Item {
							id: fr
							required property var modelData
							width: sideCol.width; height: modelData.head ? head.height : item.height
							SideHead { id: head; visible: !!fr.modelData.head; text: fr.modelData.head || "" }
							SideRow {
								id: item
								visible: !fr.modelData.head
								label: fr.modelData.n || ""
								icon: fr.modelData.icon || (fr.modelData.tag ? "list" : "folder")
								tint: fr.modelData.tag ? "#8e8e93" : fr.modelData.key === "deleted" ? "#8e8e93" : "#ff9f0a"
								note: fr.modelData.head || fr.modelData.tag ? "" : win.count(fr.modelData.key)
								selected: !fr.modelData.head && win.folder === fr.modelData.key
								aim: win.drag !== null && win.drag.key === fr.modelData.key   // a dragged note is over it
								onClicked: e => {
									if (e.button === Qt.RightButton) {
										const at = mapToItem(overlay, e.x, e.y)
										if (fr.modelData.own) win.folderMenu(at.x, at.y, fr.modelData.n)
										else if (fr.modelData.key === "deleted") win.trashMenu(at.x, at.y)
										return
									}
									win.pick(fr.modelData.key)
								}
							}
						}
					}
				}
			}
			SideRow {
				anchors.bottom: parent.bottom; anchors.bottomMargin: 8
				icon: "plus"; label: "New Folder"
				onClicked: win.newFolder()
			}
		}

		// ---------- the notes of the folder ----------
		Item {
			id: list
			x: win.sideW; y: win.barH; width: win.listW; height: parent.height - y
			ListView {
				id: lv
				anchors { fill: parent; leftMargin: 8; rightMargin: 8; bottomMargin: 8 }
				clip: true
				model: win.rows
				// The rows are made anew when a note is saved; the place scrolled to stays.
				property real keep: 0
				onContentYChanged: if (!moving && count > 0) keepTimer.restart()
				Timer { id: keepTimer; interval: 50; onTriggered: lv.keep = lv.contentY }
				onModelChanged: contentY = Math.max(0, Math.min(keep, contentHeight - height))
				delegate: Item {
					id: row
					required property var modelData
					readonly property var n: modelData.n || null
					readonly property bool on: n !== null && win.current === n.id
					width: ListView.view.width; height: n ? 62 : 30
					Text { visible: !row.n; x: 8; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.head || ""; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.ExtraBold } }
					Rectangle { visible: !!row.n; width: parent.width; height: 58; radius: 8; color: row.on ? win.chosen : rma.containsMouse ? Theme.fill : "transparent" }
					Rectangle { visible: !!row.n && !!row.n.tint; x: 10; y: 12; width: 10; height: 10; radius: 5; color: row.n && row.n.tint ? row.n.tint : "transparent" }
					Ico { visible: !!row.n && !!row.n.pinned; x: 9; y: 10; name: "pin"; size: 12; stroke: 1.9; color: row.on ? Theme.text : win.folderInk }
					Text {
						visible: !!row.n; x: row.n && (row.n.pinned || row.n.tint) ? 26 : 10; y: 8; width: parent.width - x - 10; elide: Text.ElideRight
						text: row.n ? win.titleOf(row.n) : ""; color: Theme.text
						font { family: Theme.font; pixelSize: 13; weight: Font.Bold }
					}
					Text {
						visible: !!row.n; x: 10; y: 32; width: parent.width - 20; elide: Text.ElideRight
						text: row.n ? win.when(win.inTrash ? row.n.deleted : row.n.at) + "  " + win.restOf(row.n) : ""
						color: row.on ? Theme.text : Theme.text2
						font { family: Theme.font; weight: Font.Medium; pixelSize: 12 }
					}
					MouseArea {
						id: rma
						enabled: !!row.n; width: parent.width; height: 58; hoverEnabled: true
						acceptedButtons: Qt.LeftButton | Qt.RightButton
						// A note can be dragged onto a folder of the sidebar.
						preventStealing: true
						property point from
						property bool dragging: false
						onPressed: e => { from = Qt.point(e.x, e.y); dragging = false }
						onPositionChanged: e => {
							if (!(pressedButtons & Qt.LeftButton) || win.inTrash || win.inSticky) return
							if (!dragging && Math.abs(e.x - from.x) + Math.abs(e.y - from.y) < 8) return
							dragging = true
							const at = mapToItem(overlay, e.x, e.y), s = mapToItem(sideCol, e.x, e.y), under = sideCol.childAt(s.x, s.y)
							const ok = under && under.modelData && (under.modelData.key === "loose" || under.modelData.own)
							win.drag = { id: row.n.id, title: win.titleOf(row.n), x: at.x, y: at.y, key: ok ? under.modelData.key : "" }
						}
						onReleased: {
							const d = win.drag; win.drag = null
							if (dragging && d && d.key !== "") win.move(d.id, d.key === "loose" ? "" : d.key.substring(2))
						}
						onCanceled: win.drag = null
						onClicked: e => {
							if (dragging) return
							if (win.current !== row.n.id) win.open(row.n.id)
							if (e.button === Qt.RightButton) { const at = mapToItem(overlay, e.x, e.y); win.noteMenu(at.x, at.y, row.n) }
						}
					}
				}
			}
			Text { visible: win.shown.length === 0; anchors.horizontalCenter: parent.horizontalCenter; y: 24; text: "No Notes"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 14 } }
		}
		// The divider runs the whole height of the window.
		Rectangle { x: win.sideW + win.listW; width: 1; height: parent.height; color: win.sep }

		// ---------- toolbar: capsules of round buttons, search at the far end ----------
		component Group: Rectangle {
			height: 34; radius: 17
			color: Theme.dark ? Qt.rgba(1, 1, 1, 0.075) : Qt.rgba(1, 1, 1, 0.7)
			border { width: 1; color: Theme.dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0, 0, 0, 0.06) }
		}
		component Tool: Item {
			id: tool
			property string icon
			property string label: ""       // letters in place of an icon: Aa, B, I, U
			property bool dim: false
			property bool lit: false
			property string tip: ""
			signal clicked()
			width: 34; height: 34
			opacity: dim ? 0.32 : 1
			Rectangle { anchors { fill: parent; margins: 2 } radius: 15; color: tool.lit ? Theme.fillStrong : tma.containsMouse && !tool.dim ? Theme.fill : "transparent"; scale: tma.pressed && !tool.dim ? 0.92 : 1; Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } } }
			Ico { visible: tool.label === ""; anchors.centerIn: parent; name: tool.icon; size: 17; color: Theme.text }
			Text {
				visible: tool.label !== ""; anchors.centerIn: parent; anchors.verticalCenterOffset: tool.label === "U" ? -1 : 0
				text: tool.label; color: Theme.text
				font { family: Theme.font; pixelSize: 15; weight: tool.label === "B" ? Font.ExtraBold : Font.Medium; italic: tool.label === "I"; underline: tool.label === "U"; strikeout: tool.label === "S" }
			}
			MouseArea { id: tma; anchors.fill: parent; hoverEnabled: true; onClicked: if (!tool.dim) tool.clicked() }
		}
		Item {
			id: bar
			x: win.sideW + win.listW + 1; width: parent.width - x; height: win.barH
			readonly property int tools: 10 + 34 + 12 + 34 * 7 + 10 + 34 * 2 + 10 + 34 * 4 + 12
			readonly property bool wide: width >= tools + 96 + 12
			Row {
				x: 10; y: 9; spacing: 0
				Group { width: 34; Tool { icon: "compose"; tip: "New Note"; onClicked: win.add() } }
				Item { width: 12; height: 1 }
				Group {
					width: fmtRow.width
					Row {
						id: fmtRow
						Tool { id: aa; label: "Aa"; dim: !win.rich; lit: win.formatOpen; onClicked: win.formatOpen = !win.formatOpen }
						Tool { label: "B"; dim: !win.rich; lit: win.rich && win.on("bold"); onClicked: win.format("bold") }
						Tool { label: "I"; dim: !win.rich; lit: win.rich && win.on("italic"); onClicked: win.format("italic") }
						Tool { label: "U"; dim: !win.rich; lit: win.rich && win.on("underline"); onClicked: win.format("underline") }
						Tool { icon: "checklist"; dim: !win.rich; lit: win.rich && win.on("check"); onClicked: win.format("check") }
						Tool { icon: "list"; dim: !win.rich; lit: win.rich && win.on("bullet"); onClicked: win.format("bullet") }
						Tool { icon: "numbers"; dim: !win.rich; lit: win.rich && win.on("number"); onClicked: win.format("number") }
					}
				}
				Item { width: 10; height: 1 }
				Group {
					width: addRow.width
					Row {
						id: addRow
						Tool {
							icon: "table"; tip: "Table"; dim: !win.rich; lit: win.rich && (win.tick, doc.inTable())
							onClicked: { if (!doc.inTable()) { win.table("insert"); return } const at = mapToItem(overlay, 0, height + 4); win.menu = { x: at.x, y: at.y, items: win.tableItems() } }
						}
						Tool { icon: "clip"; tip: "Attach a picture or file"; dim: !win.rich; onClicked: win.picking = true }
					}
				}
				Item { width: 10; height: 1 }
				Group {
					width: actRow.width
					Row {
						id: actRow
						Tool { icon: "pin"; dim: !win.rich; lit: win.rich && !!win.note.pinned; onClicked: win.togglePin(win.current) }
						Tool { id: moveTool; icon: "folder"; dim: !win.rich; onClicked: { const at = mapToItem(overlay, 0, height + 4); win.moveMenu(at.x, at.y, win.current) } }
						Tool { icon: "trash"; dim: !win.rich; onClicked: win.remove() }
						Tool { id: shareTool; icon: "share"; dim: !win.editable; onClicked: { const at = mapToItem(overlay, 0, height + 4); win.shareMenu(at.x, at.y) } }
					}
				}
			}
			// Search sits at the far end of the toolbar; over the list when the window is too narrow for that.
			Group {
				id: find
				x: bar.wide ? parent.width - width - 12 : -win.listW + 9
				y: bar.wide ? 9 : win.barH - 43
				width: bar.wide ? Math.min(180, parent.width - bar.tools - 12) : win.listW - 20
				Ico { x: 11; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 14; color: Theme.text2 }
				TextInput {
					id: search
					anchors { fill: parent; leftMargin: 31; rightMargin: 12 }
					verticalAlignment: TextInput.AlignVCenter; clip: true; selectByMouse: true
					color: Theme.text; selectionColor: Theme.accent; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
					onTextChanged: { win.flush(); win.query = text.trim(); if (!win.shown.some(n => n.id === win.current)) win.openFirst() }
					Text { visible: parent.text === ""; anchors.verticalCenter: parent.verticalCenter; text: "Search"; color: Theme.text2; font: parent.font }
				}
			}
		}

		// ---------- the page ----------
		Item {
			id: pageArea
			x: win.sideW + win.listW + 1; y: win.barH; width: parent.width - x; height: parent.height - y
			Text {
				visible: win.note === null; anchors.centerIn: parent
				text: win.inTrash ? "No note selected" : "Select a note, or press Ctrl+N."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 14 }
			}
			// Pictures and files dropped on the page go in where they are dropped.
			DropArea {
				anchors.fill: parent
				enabled: win.rich
				onDropped: d => {
					if (!d.hasUrls) return
					const p = editor.mapFromItem(pageArea, d.x, d.y)
					editor.cursorPosition = editor.positionAt(p.x, p.y)
					for (const u of d.urls) win.attach(String(u))
					d.accept()
				}
			}
			Flickable {
				id: page
				visible: win.note !== null
				anchors.fill: parent
				clip: true
				contentHeight: (editor.y + editor.contentHeight + 40) * win.zoom
				boundsBehavior: Flickable.StopAtBounds
				function reveal() {
					const r = editor.cursorRectangle, top = (editor.y + r.y) * win.zoom, bottom = (editor.y + r.y + r.height) * win.zoom
					if (top < contentY + 8) contentY = Math.max(0, top - 8)
					else if (bottom > contentY + height - 12) contentY = bottom - height + 12
				}
				WheelHandler {
					acceptedModifiers: Qt.ControlModifier
					onWheel: e => { win.zoom = Math.max(0.75, Math.min(2.5, win.zoom + (e.angleDelta.y > 0 ? 0.125 : -0.125))) }
				}
				Item {
					id: paper
					width: page.width / win.zoom; height: editor.y + Math.max(editor.contentHeight, (page.height / win.zoom) - editor.y - 12)
					scale: win.zoom; transformOrigin: Item.TopLeft
					Behavior on scale { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
					Text {
						anchors.horizontalCenter: parent.horizontalCenter; y: 6
						text: win.note ? (win.inTrash ? "Deleted " : "") + new Date(win.inTrash ? win.note.deleted : win.note.at).toLocaleString(Qt.locale(), "d MMMM yyyy 'at' h:mm AP") : ""
						color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 }
					}
					// A click below the last line goes to the end of the note.
					MouseArea { anchors.fill: parent; enabled: win.editable; cursorShape: Qt.IBeamCursor; onClicked: { editor.forceActiveFocus(); editor.cursorPosition = editor.length } }
					TextEdit {
						id: editor
						x: 34; y: 34; width: parent.width - 60
						textFormat: TextEdit.PlainText
						wrapMode: TextEdit.Wrap
						readOnly: !win.editable
						opacity: win.inTrash ? 0.6 : 1
						selectByMouse: true; persistentSelection: true
						color: Theme.text; selectionColor: Theme.dark ? "#8a6d1c" : "#ffe08a"; selectedTextColor: Theme.text
						font { family: Theme.font; weight: Font.Medium; pixelSize: 15 }
						tabStopDistance: 28
						onCursorPositionChanged: { doc.cursor = cursorPosition; Qt.callLater(page.reveal) }
						onSelectionStartChanged: doc.selectionStart = selectionStart
						onSelectionEndChanged: doc.selectionEnd = selectionEnd
						onActiveFocusChanged: if (!activeFocus) win.flush()
						function land(p) { if (p < 0) return false; cursorPosition = p; return true }
						// The letter (or picture) under a point, or -1.
						function charAt(x, y) {
							const at = positionAt(x, y)
							for (const c of [at - 1, at]) {
								if (c < 0 || c >= length) continue
								const a = positionToRectangle(c), b = positionToRectangle(c + 1)
								if (a.y === b.y && x >= a.x && x <= b.x && y >= a.y && y <= a.y + a.height) return c
							}
							return -1
						}
						property bool overLink: false
						HoverHandler {
							cursorShape: editor.overLink ? Qt.PointingHandCursor : Qt.IBeamCursor
							onPointChanged: { const c = editor.charAt(point.position.x, point.position.y); editor.overLink = c >= 0 && doc.linkAt(c) !== "" }
						}
						TapHandler {
							acceptedButtons: Qt.LeftButton
							// A click on a web address opens it; a double click on a picture or an attached file opens that.
							onTapped: p => { const c = editor.charAt(p.position.x, p.position.y), u = c >= 0 ? doc.linkAt(c) : ""; if (u !== "" && editor.selectedText === "") win.launch(u) }
							onDoubleTapped: p => { const c = editor.charAt(p.position.x, p.position.y), f = c >= 0 ? doc.objectAt(c) : ""; if (f !== "") win.launch(f) }
						}
						TapHandler {
							acceptedButtons: Qt.RightButton
							onTapped: p => {
								if (editor.selectedText === "") editor.cursorPosition = editor.positionAt(p.position.x, p.position.y)
								const at = editor.mapToItem(overlay, p.position.x, p.position.y); win.pageMenu(at.x, at.y)
							}
						}
						Keys.onPressed: e => {
							if (readOnly) return
							const plain = !(e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
							if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && plain && !(e.modifiers & Qt.ShiftModifier)) e.accepted = land(doc.enter())
							else if (e.key === Qt.Key_Backspace && plain) e.accepted = land(doc.backspace())
							else if (e.key === Qt.Key_Tab && plain) e.accepted = land(doc.tab(false))
							else if (e.key === Qt.Key_Backtab) e.accepted = land(doc.tab(true))
							else if (e.key === Qt.Key_V && e.modifiers === Qt.ControlModifier && win.rich) e.accepted = doc.paste()   // a picture or files; text is pasted as ever
						}
					}
					// Bullets, dashes, numbers, checkboxes and the quote bar, drawn beside their paragraphs.
					Repeater {
						model: doc.markers
						Item {
							id: mk
							required property var modelData
							readonly property bool live: modelData.end <= editor.length
							readonly property rect first: { doc.revision; editor.width; editor.contentHeight; return live ? editor.positionToRectangle(modelData.pos) : Qt.rect(0, 0, 0, 0) }
							readonly property rect last: { doc.revision; editor.width; editor.contentHeight; return live ? editor.positionToRectangle(modelData.end) : Qt.rect(0, 0, 0, 0) }
							readonly property real base: modelData.cell ? first.x - modelData.inset - (modelData.quote ? 16 : 0) : 0   // inside a table cell
							readonly property real lx: base + (modelData.quote ? 16 : 0) + modelData.inset - 28
							x: editor.x; y: editor.y + first.y; width: editor.width; height: last.y + last.height - first.y
							opacity: editor.opacity; visible: live
							Rectangle { visible: mk.modelData.quote; x: mk.base + 2; width: 3; height: parent.height; radius: 1.5; color: Theme.text2; opacity: 0.6 }
							Text {
								visible: mk.modelData.kind === "bullet" || mk.modelData.kind === "dash" || mk.modelData.kind === "number"
								x: mk.lx; width: 22; height: mk.first.height
								horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter
								text: mk.modelData.kind === "bullet" ? "\u2022" : mk.modelData.kind === "dash" ? "\u2013" : mk.modelData.label
								color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: mk.modelData.size; features: { "tnum": 1 } }
							}
							Rectangle {
								visible: mk.modelData.kind === "check"
								x: mk.lx + 3; y: (mk.first.height - height) / 2; width: 17; height: 17; radius: 8.5
								color: mk.modelData.checked ? "#f5b90f" : "transparent"
								border { width: mk.modelData.checked ? 0 : 1.5; color: Theme.text2 }
								scale: cma.pressed ? 0.88 : 1
								Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
								Ico { visible: mk.modelData.checked; anchors.centerIn: parent; name: "check"; size: 11; stroke: 3; color: "#ffffff" }
								MouseArea { id: cma; anchors { fill: parent; margins: -4 } enabled: win.editable; onClicked: doc.toggleCheck(mk.modelData.pos) }
							}
						}
					}
				}
			}
		}

		// ---------- things that float over the window: the Aa popover, menus, sheets ----------
		Item {
			id: overlay
			anchors.fill: parent
			z: 50
			MouseArea { anchors.fill: parent; visible: win.menu !== null || win.formatOpen; acceptedButtons: Qt.AllButtons; onPressed: { win.menu = null; win.formatOpen = false } }

			// The Aa popover of macOS Notes: B I U S and highlight on top, the paragraph styles, the lists,
			// block quote, then indent and alignment. It lives inside the window, so the note keeps the keyboard.
			Item {
				id: fmt
				visible: opacity > 0
				opacity: win.formatOpen ? 1 : 0
				scale: win.formatOpen ? 1 : 0.96
				transformOrigin: Item.Top
				Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
				Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
				readonly property real anchorX: bar.x + 10 + 34 + 12 + 17
				x: Math.max(8, Math.min(anchorX - 48, parent.width - width - 8)); y: 50
				width: 224; height: fmtCol.height + 16
				Rectangle { x: fmt.anchorX - fmt.x - 7; y: -6; width: 14; height: 14; rotation: 45; color: win.popFill; border { width: 1; color: win.sep } }
				Rectangle { anchors.fill: parent; radius: 12; color: win.popFill; border { width: 1; color: win.sep } }
				Rectangle { x: fmt.anchorX - fmt.x - 9; y: 1; width: 18; height: 8; color: win.popFill }
				MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
				component Rule: Item { width: fmtCol.width; height: 9; Rectangle { anchors.centerIn: parent; width: parent.width - 12; height: 1; color: win.sep } }
				component Cell: Item {
					id: cell
					property string name
					property string label: ""
					property string icon: ""
					property bool toggle: true
					height: 30
					Rectangle { anchors { fill: parent; rightMargin: 2 } radius: 8; color: cell.toggle && win.formatOpen && win.on(cell.name) ? Theme.fillStrong : cm.containsMouse ? Theme.fill : "transparent" }
					Ico { visible: cell.icon !== ""; anchors.centerIn: parent; name: cell.icon; size: 16; color: Theme.text }
					Text { visible: cell.label !== ""; anchors.centerIn: parent; text: cell.label; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: cell.label === "B" ? Font.ExtraBold : Font.Medium; italic: cell.label === "I"; underline: cell.label === "U"; strikeout: cell.label === "S" } }
					MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; onClicked: win.format(cell.name) }   // the toggles leave the popover open
				}
				component Choice: Item {
					id: ch
					property string name
					property string label
					property int px: 13
					property int weight: Font.Medium
					property string face: Theme.font
					width: fmtCol.width; height: Math.max(26, px + 13)
					Rectangle { anchors.fill: parent; radius: 7; color: chm.containsMouse ? Theme.accent : "transparent" }
					Ico { visible: win.formatOpen && win.on(ch.name); x: 8; anchors.verticalCenter: parent.verticalCenter; name: "check"; size: 12; stroke: 2.2; color: chm.containsMouse ? "#ffffff" : Theme.text }
					Text { x: 28; anchors.verticalCenter: parent.verticalCenter; text: ch.label; color: chm.containsMouse ? "#ffffff" : Theme.text; font { family: ch.face; pixelSize: ch.px; weight: ch.weight } }
					MouseArea { id: chm; anchors.fill: parent; hoverEnabled: true; onClicked: { win.format(ch.name); win.formatOpen = false } }   // styles and lists close it, as a menu does
				}
				Column {
					id: fmtCol
					x: 8; y: 8; width: parent.width - 16
					Row {
						Cell { width: fmtCol.width / 4; name: "bold"; label: "B" }
						Cell { width: fmtCol.width / 4; name: "italic"; label: "I" }
						Cell { width: fmtCol.width / 4; name: "underline"; label: "U" }
						Cell { width: fmtCol.width / 4; name: "strike"; label: "S" }
					}
					Row {
						Repeater {
							model: doc.markColors()
							Item {
								id: mc
								required property string modelData
								required property int index
								width: fmtCol.width / 6; height: 30
								Rectangle { anchors.centerIn: parent; width: 24; height: 24; radius: 12; color: "transparent"; border { width: 1.5; color: Theme.text2 } visible: mcm.containsMouse || (win.formatOpen && win.on("mark" + mc.index) && mc.index > 0) }
								Rectangle {
									anchors.centerIn: parent; width: 16; height: 16; radius: 8
									color: mc.index === 0 ? "transparent" : mc.modelData
									border { width: mc.index === 0 ? 1.4 : 0; color: Theme.text2 }
									Rectangle { visible: mc.index === 0; anchors.centerIn: parent; width: 14; height: 1.4; rotation: -45; color: Theme.text2 }
								}
								MouseArea { id: mcm; anchors.fill: parent; hoverEnabled: true; onClicked: win.format("mark" + mc.index) }
							}
						}
					}
					Rule {}
					Choice { name: "title"; label: "Title"; px: 20; weight: Font.ExtraBold }
					Choice { name: "heading"; label: "Heading"; px: 16; weight: Font.ExtraBold }
					Choice { name: "subheading"; label: "Subheading"; px: 14; weight: Font.Bold }
					Choice { name: "body"; label: "Body" }
					Choice { name: "mono"; label: "Monostyled"; face: "JetBrains Mono" }
					Rule {}
					Choice { name: "bullet"; label: "\u2022   Bulleted List" }
					Choice { name: "dash"; label: "\u2013   Dashed List" }
					Choice { name: "number"; label: "1.  Numbered List" }
					Choice { name: "check"; label: "\u25cb  Checklist" }
					Rule {}
					Choice { name: "quote"; label: "|   Block Quote" }
					Rule {}
					Row {
						Cell { width: fmtCol.width / 5; name: "outdent"; icon: "outdent"; toggle: false }
						Cell { width: fmtCol.width / 5; name: "indent"; icon: "indent"; toggle: false }
						Cell { width: fmtCol.width / 5; name: "left"; icon: "alignl" }
						Cell { width: fmtCol.width / 5; name: "center"; icon: "alignc" }
						Cell { width: fmtCol.width / 5; name: "right"; icon: "alignr" }
					}
				}
			}

			// Menu
			Rectangle {
				id: pop
				visible: win.menu !== null
				x: win.menu ? Math.max(8, Math.min(win.menu.x, overlay.width - width - 8)) : 0
				y: win.menu ? Math.max(8, Math.min(win.menu.y, overlay.height - height - 8)) : 0
				width: 230; height: popCol.implicitHeight + 10; radius: 10
				color: win.popFill
				border { width: 1; color: win.sep }
				MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
				Column {
					id: popCol
					x: 5; y: 5; width: parent.width - 10
					Repeater {
						model: win.menu ? win.menu.items : []
						Item {
							id: mi
							required property var modelData
							readonly property bool off: !!modelData && !modelData[1]
							width: popCol.width; height: modelData ? 24 : 9
							Rectangle { visible: !mi.modelData; anchors.centerIn: parent; width: parent.width - 16; height: 1; color: win.sep }
							Rectangle { visible: !!mi.modelData && !mi.off && mm.containsMouse; anchors.fill: parent; radius: 6; color: Theme.accent }
							Text { visible: !!mi.modelData; x: 10; width: parent.width - 20; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: mi.modelData ? mi.modelData[0] : ""; color: mm.containsMouse && !mi.off ? "#ffffff" : Theme.text; opacity: mi.off ? 0.35 : 1; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
							MouseArea { id: mm; enabled: !!mi.modelData; anchors.fill: parent; hoverEnabled: true; onClicked: { if (mi.off) return; const run = mi.modelData[1]; win.menu = null; run() } }
						}
					}
				}
			}

			// The note being dragged to a folder.
			Rectangle {
				visible: win.drag !== null
				x: win.drag ? win.drag.x + 12 : 0; y: win.drag ? win.drag.y + 10 : 0
				width: Math.min(220, ghost.implicitWidth + 28); height: 30; radius: 15
				color: win.chosen; opacity: 0.94
				border { width: 1; color: win.sep }
				Text { id: ghost; anchors { fill: parent; leftMargin: 14; rightMargin: 14 } verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; text: win.drag ? win.drag.title : ""; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.Bold } }
			}

			// Choosing a picture or file to attach.
			Rectangle {
				anchors.fill: parent; visible: opacity > 0
				color: Qt.rgba(0, 0, 0, 0.28); opacity: win.picking ? 1 : 0
				Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
				MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true; onWheel: e => e.accepted = true; onClicked: win.picking = false }
			}
			Rectangle {
				id: chooser
				property string dir: win.home + "/Pictures"
				property string file: ""
				readonly property var places: ["Pictures", "Documents", "Desktop", "Downloads", "Home"]
				function go(to) { dir = to; file = "" }
				function accept() { if (file === "") return; const f = file; win.picking = false; file = ""; win.attach(f) }
				visible: opacity > 0
				opacity: win.picking ? 1 : 0
				scale: win.picking ? 1 : 0.96
				Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
				Behavior on scale { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
				anchors.centerIn: parent
				width: 480; height: Math.min(440, overlay.height - 40); radius: 20
				color: win.popFill
				border { width: 1; color: win.sep }
				MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
				UiFolder { id: entries; path: chooser.dir; showDirsFirst: true; showHidden: false; sortField: FolderListModel.Name }
				Text { x: 18; y: 16; text: "Attach a picture or file"; color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.ExtraBold } }
				Row {
					x: 18; y: 46; spacing: 6
					Repeater {
						model: chooser.places
						Rectangle {
							id: place
							required property string modelData
							readonly property string path: modelData === "Home" ? win.home : win.home + "/" + modelData
							readonly property bool on: chooser.dir === path
							width: placeText.implicitWidth + 22; height: 26; radius: 13
							color: on ? Theme.accent : Theme.fill
							Text { id: placeText; anchors.centerIn: parent; text: place.modelData; color: place.on ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
							MouseArea { anchors.fill: parent; onClicked: chooser.go(place.path) }
						}
					}
				}
				Item {
					x: 18; y: 82; width: parent.width - 36; height: 24
					Rectangle { width: 24; height: 24; radius: 12; color: upArea.containsMouse ? Theme.fillStrong : Theme.fill; opacity: chooser.dir === "/" ? 0.4 : 1
						Ico { anchors.centerIn: parent; name: "chevron"; size: 13; rotation: 180; color: Theme.text }
						MouseArea { id: upArea; anchors.fill: parent; hoverEnabled: true; onClicked: { const up = chooser.dir.replace(/\/[^\/]*$/, ""); chooser.go(up === "" ? "/" : up) } }
					}
					Text { x: 32; width: parent.width - 32; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideMiddle; text: chooser.dir === win.home ? "Home" : chooser.dir.replace(win.home + "/", ""); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
				}
				Rectangle {
					x: 18; y: 112; width: parent.width - 36; height: parent.height - y - 62; radius: 12
					color: Theme.fill
					ListView {
						anchors { fill: parent; margins: 4 }
						clip: true
						model: entries
						delegate: Item {
							id: entry
							required property string fileName
							required property string filePath
							required property bool fileIsDir
							readonly property bool on: chooser.file === filePath
							width: ListView.view.width; height: 30
							Rectangle { anchors.fill: parent; radius: 8; color: entry.on ? Theme.accent : entryArea.containsMouse ? Theme.fillStrong : "transparent" }
							Ico { x: 8; anchors.verticalCenter: parent.verticalCenter; size: 16; name: entry.fileIsDir ? "folder" : /\.(png|jpe?g|gif|webp|bmp|svg)$/i.test(entry.fileName) ? "image" : "doc"; color: entry.on ? "#ffffff" : entry.fileIsDir ? win.folderInk : Theme.text2 }
							Text { x: 32; width: parent.width - 40; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideMiddle; text: entry.fileName; color: entry.on ? "#ffffff" : Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
							MouseArea {
								id: entryArea
								anchors.fill: parent; hoverEnabled: true
								onClicked: { if (entry.fileIsDir) chooser.go(entry.filePath); else chooser.file = entry.filePath }
								onDoubleClicked: if (!entry.fileIsDir) { chooser.file = entry.filePath; chooser.accept() }
							}
						}
					}
					Text { visible: entries.count === 0; anchors.centerIn: parent; text: "Nothing here"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
				}
				Row {
					anchors { right: parent.right; bottom: parent.bottom; rightMargin: 18; bottomMargin: 16 }
					spacing: 8
					Btn { label: "Cancel"; onClicked: win.picking = false }
					Btn { label: "Attach"; main: true; opacity: chooser.file === "" ? 0.45 : 1; onClicked: chooser.accept() }
				}
			}

			// Sheet: a question, a name to type, or where to export to.
			Rectangle {
				anchors.fill: parent; visible: opacity > 0
				color: Qt.rgba(0, 0, 0, 0.28); opacity: win.sheet !== null ? 1 : 0
				Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
				MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true; onWheel: e => e.accepted = true }
			}
			Rectangle {
				id: sh
				property var s: null     // the sheet last shown stays drawn while it fades away
				Connections { target: win; function onSheetChanged() { if (win.sheet !== null) { sh.s = win.sheet; sh.where = win.sheet.where || "Documents"; name.text = win.sheet.field || ""; if (win.sheet.field !== undefined) { name.forceActiveFocus(); name.selectAll() } else sh.forceActiveFocus() } else editor.forceActiveFocus() } }
				property string where: "Documents"
				visible: opacity > 0
				opacity: win.sheet !== null ? 1 : 0
				scale: win.sheet !== null ? 1 : 0.96
				Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
				Behavior on scale { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
				anchors.centerIn: parent
				width: 320; height: shCol.height + 36; radius: 20
				color: win.popFill
				border { width: 1; color: win.sep }
				function accept() { const s = win.sheet; if (!s) return; const text = name.text.trim(); if (s.field !== undefined && text === "") return; win.sheet = null; s.run(text, sh.where) }
				function dismiss() { const s = win.sheet; win.sheet = null; if (s && s.cancel) s.cancel() }
				Keys.onReturnPressed: accept()
				Keys.onEnterPressed: accept()
				Column {
					id: shCol
					x: 18; y: 18; width: parent.width - 36; spacing: 10
					Text { width: parent.width; wrapMode: Text.Wrap; text: sh.s ? sh.s.title : ""; color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.ExtraBold } }
					Text { visible: text !== ""; width: parent.width; wrapMode: Text.Wrap; text: sh.s ? sh.s.message || "" : ""; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
					Rectangle {
						visible: !!sh.s && sh.s.field !== undefined
						width: parent.width; height: 30; radius: 15; color: Theme.fill
						border { width: name.activeFocus ? 2 : 0; color: Theme.accent }
						TextInput {
							id: name
							anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
							verticalAlignment: TextInput.AlignVCenter; clip: true; selectByMouse: true
							color: Theme.text; selectionColor: Theme.accent; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
							onAccepted: sh.accept()
						}
					}
					Row {
						visible: !!sh.s && !!sh.s.where
						spacing: 8
						Text { anchors.verticalCenter: parent.verticalCenter; text: "Where:"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
						Rectangle {
							width: whereRow.width + 4; height: 28; radius: 14; color: Theme.fill
							Row {
								id: whereRow
								x: 2; y: 2
								Repeater {
									model: ["Documents", "Desktop", "Downloads"]
									Rectangle {
										id: wb
										required property string modelData
										width: wt.implicitWidth + 18; height: 24; radius: 12
										color: sh.where === modelData ? (Theme.dark ? Qt.rgba(1, 1, 1, 0.22) : "#ffffff") : "transparent"
										Text { id: wt; anchors.centerIn: parent; text: wb.modelData; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: sh.where === wb.modelData ? Font.Bold : Font.Medium } }
										MouseArea { anchors.fill: parent; onClicked: sh.where = wb.modelData }
									}
								}
							}
						}
					}
					Item { width: 1; height: 2 }
					Row {
						anchors.right: parent.right; spacing: 8
						layoutDirection: Qt.LeftToRight
						component Btn: Rectangle {
							id: btn
							property string label
							property bool main: false
							property bool danger: false
							signal clicked()
							width: Math.max(76, bt.implicitWidth + 28); height: 30; radius: 15
							color: main ? (danger ? "#ff453a" : Theme.accent) : Theme.fillStrong
							opacity: bm.pressed ? 0.8 : 1
							Text { id: bt; anchors.centerIn: parent; text: btn.label; color: btn.main ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: 13; weight: btn.main ? Font.Bold : Font.DemiBold } }
							MouseArea { id: bm; anchors.fill: parent; onClicked: btn.clicked() }
						}
						Btn { visible: !!sh.s && !!sh.s.other; label: sh.s && sh.s.other ? sh.s.other : ""; onClicked: { const s = win.sheet; win.sheet = null; if (s && s.alt) s.alt() } }
						Btn { visible: !!sh.s && !sh.s.single && !sh.s.other; label: "Cancel"; onClicked: sh.dismiss() }
						Btn { label: sh.s ? sh.s.ok : ""; main: true; danger: !!sh.s && !!sh.s.danger; onClicked: sh.accept() }
					}
				}
			}
		}
	}
}
