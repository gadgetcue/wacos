//@ pragma UseQApplication
//@ pragma AppId org.wacos.Sheets
import Quickshell
import Quickshell.Io
import QtQuick
import "lib/Formula.js" as Formula

// Sheets: csv, tsv and xlsx open in a grid and are edited in place, with formulas, a formula bar,
// selection totals, copy and paste, undo, find, and sheet tabs. Reading and writing is done by
// /usr/bin/wacos-sheet, which keeps everything in an xlsx that was not touched.
ShellRoot {
	AppWindow {
		id: win
		title: (path === "" ? "Untitled" : path.split("/").pop()) + (dirty ? " — Edited" : "")
		implicitWidth: 1000
		implicitHeight: 660
		minimumSize: Qt.size(640, 400)
		quitOnClose: false
		onShut: close(true)

		readonly property int rowH: 26
		readonly property int headW: 48
		property string path: ""
		property string kind: "csv"
		property string readonlyWhy: ""
		property var sheets: [{ name: "Sheet 1", cells: {}, widths: {}, rows: 0, cols: 0 }]
		property int active: 0
		readonly property var sheet: sheets[active]
		property int rev: 0               // bumps whenever cells change
		property bool dirty: false
		property int edits: 0
		property var sel: ({ r: 0, c: 0, r2: 0, c2: 0 })
		property bool editing: false
		property var undoStack: []
		property var redoStack: []
		property string flash: ""
		property var values: ({})          // worked-out formulas for this rev
		function say(t) { flash = t; flashOff.restart() }
		Timer { id: flashOff; interval: 3500; onTriggered: win.flash = "" }
		onRevChanged: values = ({})

		function colName(c) { let s = ""; c++; while (c > 0) { const r = (c - 1) % 26; s = String.fromCharCode(65 + r) + s; c = Math.floor((c - 1) / 26) } return s }
		function cell(r, c) { return sheet.cells[r + "," + c] }
		function raw(r, c) { const x = cell(r, c); return x ? (x.f !== "" ? x.f : x.v) : "" }
		// What a cell shows: its value, or its formula worked out (a cycle gives #CYCLE!).
		function value(r, c) {
			const x = cell(r, c); if (!x) return ""
			if (x.f === "") return x.v
			const k = r + "," + c
			if (values[k] !== undefined) return values[k]
			if (!x.edited && x.v !== "") return x.v
			values[k] = "#CYCLE!"
			const v = Formula.show(Formula.evaluate(x.f, (a, b) => value(a, b)))
			values[k] = v
			return v
		}
		function isNumber(t) { return t !== "" && !isNaN(Number(t)) }

		property var changed: []
		// Sets several cells as one undoable step: [[r, c, text]].
		function put(list, record) {
			if (readonlyWhy !== "") { say(readonlyWhy); return }
			const s = sheet, back = []
			for (const e of list) {
				const k = e[0] + "," + e[1], old = s.cells[k]
				const before = old ? (old.f !== "" ? old.f : old.v) : ""
				if (before === e[2]) continue
				back.push([e[0], e[1], before])
				const text = String(e[2])
				s.cells[k] = { v: text.startsWith("=") && text.length > 1 ? "" : text, f: text.startsWith("=") && text.length > 1 ? text : "", edited: true }
				s.rows = Math.max(s.rows, e[0] + 1); s.cols = Math.max(s.cols, e[1] + 1)
			}
			if (back.length === 0) return
			// Any formula may read what changed, so work them all out again.
			for (const k in s.cells) if (s.cells[k].f !== "") s.cells[k].edited = true
			if (record !== false) { undoStack = undoStack.concat([{ sheet: active, cells: back }]).slice(-200); redoStack = [] }
			dirty = true; edits++; rev++
		}
		function step(from, to) {
			if (from.length === 0) return
			const u = from.pop(); active = u.sheet
			const now = u.cells.map(e => [e[0], e[1], raw(e[0], e[1])])
			put(u.cells, false); to.push({ sheet: u.sheet, cells: now })
			sel = { r: u.cells[0][0], c: u.cells[0][1], r2: u.cells[0][0], c2: u.cells[0][1] }
		}
		function undo() { const f = undoStack.slice(), t = redoStack.slice(); step(f, t); undoStack = f; redoStack = t }
		function redo() { const f = redoStack.slice(), t = undoStack.slice(); step(f, t); redoStack = f; undoStack = t }

		readonly property var range: ({ r0: Math.min(sel.r, sel.r2), r1: Math.max(sel.r, sel.r2), c0: Math.min(sel.c, sel.c2), c1: Math.max(sel.c, sel.c2) })
		function select(r, c, extend) {
			r = Math.max(0, Math.min(99999, r)); c = Math.max(0, Math.min(255, c))
			sel = extend ? { r: sel.r, c: sel.c, r2: r, c2: c } : { r: r, c: c, r2: r, c2: c }
			view.reveal(r, c)
		}
		function clearSelection() { const l = []; for (let r = range.r0; r <= Math.min(range.r1, sheet.rows - 1); r++) for (let c = range.c0; c <= Math.min(range.c1, sheet.cols - 1); c++) if (cell(r, c)) l.push([r, c, ""]); put(l) }
		function selectionText() {
			const out = []
			for (let r = range.r0; r <= Math.min(range.r1, Math.max(range.r0, sheet.rows - 1)); r++) { const line = []; for (let c = range.c0; c <= Math.min(range.c1, Math.max(range.c0, sheet.cols - 1)); c++) line.push(value(r, c)); out.push(line.join("\t")) }
			return out.join("\n")
		}
		function copy() { launch(["wl-copy", "--", selectionText()]) }
		function paste(text) {
			const lines = text.replace(/\r/g, "").replace(/\n$/, "").split("\n").map(l => l.split("\t")), l = []
			// One value pasted over a range fills it.
			if (lines.length === 1 && lines[0].length === 1) { for (let r = range.r0; r <= range.r1; r++) for (let c = range.c0; c <= range.c1; c++) l.push([r, c, lines[0][0]]) }
			else lines.forEach((line, i) => line.forEach((v, j) => l.push([range.r0 + i, range.c0 + j, v])))
			put(l)
		}
		readonly property string totals: {
			rev
			if (range.r0 === range.r1 && range.c0 === range.c1) return ""
			let n = 0, sum = 0, count = 0
			for (let r = range.r0; r <= Math.min(range.r1, sheet.rows - 1); r++) for (let c = range.c0; c <= Math.min(range.c1, sheet.cols - 1); c++) { const v = value(r, c); if (v !== "") count++; if (isNumber(v)) { n++; sum += Number(v) } }
			return n > 0 ? "Sum " + Formula.show(sum) + "   Average " + Formula.show(sum / n) + "   Count " + count : count > 0 ? "Count " + count : ""
		}

		// Whole rows and columns (csv and tsv only, where there is no formatting to move).
		function reshape(fn) {
			const s = sheet, grid = matrix()
			fn(grid)
			const cells = {}; let cols = 0
			grid.forEach((line, r) => { cols = Math.max(cols, line.length); line.forEach((v, c) => { if (v !== "") cells[r + "," + c] = { v: v.startsWith("=") && v.length > 1 ? "" : v, f: v.startsWith("=") && v.length > 1 ? v : "", edited: true } }) })
			s.cells = cells; s.rows = grid.length; s.cols = cols
			undoStack = []; redoStack = []; dirty = true; edits++; rev++
		}
		function matrix() { const g = []; for (let r = 0; r < sheet.rows; r++) { const line = []; for (let c = 0; c < sheet.cols; c++) line.push(raw(r, c)); g.push(line) } return g }
		function sortBy(col, up) {
			const key = v => isNumber(v) ? [0, Number(v), ""] : v === "" ? [2, 0, ""] : [1, 0, v.toLowerCase()]
			reshape(g => {
				const head = g.length > 1 && !isNumber(g[0][col] || "") ? g.shift() : null
				g.sort((a, b) => { const x = key(a[col] || ""), y = key(b[col] || ""); if (x[0] !== y[0]) return x[0] - y[0]; const d = x[0] === 0 ? x[1] - y[1] : x[2].localeCompare(y[2]); return up ? d : -d })
				if (head) g.unshift(head)
			})
		}

		// ---- Files ----
		Process {
			id: reader
			property string file: ""
			stdout: StdioCollector {
				onStreamFinished: {
					let d; try { d = JSON.parse(text) } catch (e) { win.say("Can't open " + reader.file.split("/").pop()); return }
					win.sheets = d.sheets.map(s => { const cells = {}; for (const e of s.cells) cells[e[0] + "," + e[1]] = { v: e[2], f: e[3], edited: false }; return { name: s.name, cells: cells, widths: {}, rows: s.rows, cols: s.cols } })
					win.active = 0; win.path = reader.file; win.kind = d.kind; win.readonlyWhy = d.readonly
					win.dirty = false; win.undoStack = []; win.redoStack = []; win.rev++
					win.autosize(); win.select(0, 0)
					if (d.readonly !== "") win.say(d.readonly)
				}
			}
		}
		function load(p) { reader.file = p; reader.command = ["wacos-sheet", "read", p]; reader.running = true }
		function autosize() {
			const s = sheet
			for (let c = 0; c < Math.min(s.cols, 60); c++) {
				let w = 0
				for (let r = 0; r < Math.min(s.rows, 80); r++) w = Math.max(w, String(value(r, c)).length)
				s.widths[c] = Math.max(72, Math.min(280, w * 7.4 + 18))
			}
			rev++
		}
		function colW(c) { rev; return sheet.widths[c] || 96 }

		Process {
			id: writer
			property string out: ""
			property var then: null
			stdinEnabled: true
			onStarted: { write(payload); stdinEnabled = false }
			property string payload: ""
			property int wrote: 0
			onExited: code => {
				stdinEnabled = true
				const f = then; then = null
				if (code === 0) { win.path = out; win.kind = /\.xlsx$/i.test(out) ? "xlsx" : "csv"; win.dirty = win.edits !== wrote; win.say("Saved"); if (f) f() }
				else win.say("Couldn't save")
			}
		}
		function save(then) {
			commit(0, 0)   // what is still being typed in a cell belongs to the file
			if (readonlyWhy !== "") { say(readonlyWhy); return }
			if (path === "") { saveAs(then); return }
			write(path, path, then)
		}
		function saveAs(then) { commit(0, 0); files.save(path === "" ? "Untitled" : path.split("/").pop().replace(/\.[^.]+$/, ""), kind === "xlsx" ? ["xlsx", "csv", "tsv"] : ["csv", "xlsx", "tsv"], p => write(path, p, then)) }
		function write(from, out, then) {
			if (writer.running) return
			const xlsx = /\.xlsx$/i.test(out)
			if (readonlyWhy !== "" && out === from) { say(readonlyWhy); return }
			let data, src = out
			if (xlsx) {
				// Changed cells go into the file they came from; a new xlsx is given every cell.
				const keep = from !== "" && /\.xlsx$/i.test(from)
				const edits = {}
				const list = keep ? sheets : [sheet]
				list.forEach((s, i) => { const l = []; for (const k in s.cells) { const x = s.cells[k]; if (keep && !x.edited) continue; const rc = k.split(",").map(Number); l.push([rc[0], rc[1], x.f !== "" ? x.f : x.v]) } l.sort((a, b) => a[0] - b[0] || a[1] - b[1]); if (l.length) edits[i] = l })
				data = JSON.stringify({ edits: edits, fresh: !keep })
				src = keep ? from : out
			} else {
				const g = []; for (let r = 0; r < sheet.rows; r++) { const line = []; for (let c = 0; c < sheet.cols; c++) line.push(/\.xlsx$/i.test(from) ? value(r, c) : raw(r, c)); g.push(line) }
				data = JSON.stringify({ rows: g })
				src = from !== "" && !/\.xlsx$/i.test(from) ? from : out
			}
			writer.wrote = edits; writer.payload = data; writer.out = out; writer.then = then || null
			writer.command = ["wacos-sheet", "save", src].concat(src !== out ? [out] : [])
			writer.running = true
		}
		// Closed by the compositor (a keyboard shortcut, the Window menu) the window is already gone, so it is
		// shown again to ask; otherwise the app would stay running unseen and could not be opened again.
		function close(byCompositor) { commit(0, 0); if (dirty) { if (byCompositor) reopen(); closeSheet.open = true } else Qt.quit() }
		function open() { files.open(["csv", "tsv", "xlsx"], p => { if (dirty || path !== "") launch(["wacos-app", "sheets", p]); else load(p) }) }
		Process { id: spawn }
		function launch(cmd) { spawn.command = cmd; spawn.startDetached() }
		Process { id: clip; command: ["wl-paste", "-n"]; stdout: StdioCollector { onStreamFinished: { if (text !== "") win.paste(text) } } }

		Component.onCompleted: { const p = Quickshell.env("WACOS_OPEN"); if (p) load(p) }

		// ---- Editing ----
		function begin(text) {
			if (readonlyWhy !== "") { say(readonlyWhy); return }
			editor.text = text !== undefined ? text : raw(sel.r, sel.c)
			editing = true; view.reveal(sel.r, sel.c)
			editor.forceActiveFocus(); editor.cursorPosition = editor.text.length
		}
		function commit(dr, dc) {
			if (!editing) return
			editing = false
			put([[sel.r, sel.c, editor.text]])
			root.forceActiveFocus()
			if (dr || dc) select(sel.r + dr, sel.c + dc)
		}
		function cancel() { editing = false; root.forceActiveFocus() }

		// ---- Find ----
		property var hits: []
		property int hitAt: -1
		function find(q, stepBy) {
			const list = []; q = q.toLowerCase()
			if (q !== "") for (const k in sheet.cells) { const rc = k.split(",").map(Number); if (String(value(rc[0], rc[1])).toLowerCase().indexOf(q) >= 0) list.push(rc) }
			list.sort((a, b) => a[0] - b[0] || a[1] - b[1])
			hits = list
			if (list.length === 0) { hitAt = -1; return }
			hitAt = stepBy === 0 ? 0 : (hitAt + stepBy + list.length) % list.length
			select(list[hitAt][0], list[hitAt][1])
		}

		function menuAt(x, y) {
			const l = [["Cut", () => { copy(); clearSelection() }], ["Copy", () => copy()], ["Paste", () => clip.running = true], ["Clear", () => clearSelection()]]
			if (kind === "csv" && readonlyWhy === "") {
				l.push(null)
				l.push(["Insert Row Above", () => reshape(g => g.splice(range.r0, 0, []))])
				l.push(["Delete Row", () => reshape(g => g.splice(range.r0, range.r1 - range.r0 + 1))])
				l.push(["Insert Column Before", () => reshape(g => g.forEach(r => r.splice(range.c0, 0, "")))])
				l.push(["Delete Column", () => reshape(g => g.forEach(r => r.splice(range.c0, range.c1 - range.c0 + 1)))])
				l.push(null)
				l.push(["Sort A to Z", () => sortBy(sel.c, true)])
				l.push(["Sort Z to A", () => sortBy(sel.c, false)])
			}
			menu.popup(x, y, l)
		}

		Item {
			id: root
			anchors.fill: parent
			focus: true
			Keys.onPressed: e => {
				if (win.editing) return
				const m = e.modifiers, cmd = m & (Qt.ControlModifier | Qt.MetaModifier), shift = m & Qt.ShiftModifier
				const s = win.sel
				e.accepted = true
				if (cmd) {
					switch (e.key) {
					case Qt.Key_S: if (shift) win.saveAs(); else win.save(); return
					case Qt.Key_O: win.open(); return
					case Qt.Key_N: win.launch(["wacos-app", "sheets", ""]); return
					case Qt.Key_Z: if (shift) win.redo(); else win.undo(); return
					case Qt.Key_Y: win.redo(); return
					case Qt.Key_C: win.copy(); return
					case Qt.Key_X: win.copy(); win.clearSelection(); return
					case Qt.Key_V: clip.running = true; return
					case Qt.Key_A: win.sel = { r: 0, c: 0, r2: Math.max(0, win.sheet.rows - 1), c2: Math.max(0, win.sheet.cols - 1) }; return
					case Qt.Key_F: finder.shown = true; findField.input.forceActiveFocus(); return
					case Qt.Key_W: win.close(); return
					}
					if (e.key === Qt.Key_Home) { win.select(0, 0); return }
					e.accepted = false; return
				}
				const at = shift ? { r: s.r2, c: s.c2 } : { r: s.r, c: s.c }
				switch (e.key) {
				case Qt.Key_Up: win.select(at.r - 1, at.c, shift); return
				case Qt.Key_Down: win.select(at.r + 1, at.c, shift); return
				case Qt.Key_Left: win.select(at.r, at.c - 1, shift); return
				case Qt.Key_Right: win.select(at.r, at.c + 1, shift); return
				case Qt.Key_Tab: win.select(s.r, s.c + 1); return
				case Qt.Key_Backtab: win.select(s.r, s.c - 1); return
				case Qt.Key_Return: case Qt.Key_Enter: win.select(s.r + (shift ? -1 : 1), s.c); return
				case Qt.Key_Home: win.select(s.r, 0, shift); return
				case Qt.Key_PageDown: win.select(at.r + 20, at.c, shift); return
				case Qt.Key_PageUp: win.select(at.r - 20, at.c, shift); return
				case Qt.Key_Delete: case Qt.Key_Backspace: win.clearSelection(); return
				case Qt.Key_F2: win.begin(); return
				case Qt.Key_Escape: finder.shown = false; return
				}
				if (e.text !== "" && e.text.charCodeAt(0) >= 32) win.begin(e.text)
				else e.accepted = false
			}

			// ---- Toolbar ----
			Item {
				id: bar
				x: win.lightsWidth; width: parent.width - x; height: 46
				Row {
					x: 4; anchors.verticalCenter: parent.verticalCenter; spacing: 8
					UiGroup {
						UiTool { icon: "folder"; onClicked: win.open() }
						UiTool { icon: "save"; onClicked: win.save() }
					}
					UiGroup {
						UiTool { icon: "undo"; enabled: win.undoStack.length > 0; onClicked: win.undo() }
						UiTool { icon: "redo"; enabled: win.redoStack.length > 0; onClicked: win.redo() }
					}
				}
				Text { anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - 380); elide: Text.ElideMiddle; text: win.flash !== "" ? win.flash : win.title; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.Bold } }
				Row {
					anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } spacing: 8
					UiGroup {
						UiTool { icon: "search"; on: finder.shown; onClicked: { finder.shown = !finder.shown; if (finder.shown) findField.input.forceActiveFocus(); else root.forceActiveFocus() } }
						UiTool { icon: "dots"; onClicked: { const at = mapToItem(root, 0, height + 6); menu.popup(at.x - 160, at.y, [["New", () => win.launch(["wacos-app", "sheets", ""])], ["Open…", () => win.open()], null, ["Save", () => win.save()], ["Save As…", () => win.saveAs()], null, ["Fit Column Widths", () => win.autosize()]]) } }
					}
				}
			}

			// ---- Formula bar ----
			Item {
				id: formulaBar
				anchors { top: bar.bottom; left: parent.left; right: parent.right } height: 34
				Rectangle {
					x: 10; y: 2; width: 72; height: 28; radius: 14; color: Theme.fill
					Text { anchors.centerIn: parent; text: win.colName(win.sel.c) + (win.sel.r + 1); color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
				}
				Rectangle {
					x: 90; y: 2; width: parent.width - 100; height: 28; radius: 14; color: Theme.fill
					Text { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "ƒx"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12; italic: true } }
					Text { x: 40; width: parent.width - 52; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: { win.rev; return win.editing ? editor.text : win.raw(win.sel.r, win.sel.c) } color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
					MouseArea { anchors.fill: parent; onClicked: win.begin() }
				}
			}

			// ---- The grid ----
			Item {
				id: view
				anchors { top: formulaBar.bottom; left: parent.left; right: parent.right; bottom: foot.top }
				clip: true
				property real sx: 0
				property real sy: 0
				readonly property int lastRow: Math.max(win.sheet.rows + 30, win.sel.r2 + 30, Math.ceil(height / win.rowH) + 1)
				readonly property int lastCol: Math.max(win.sheet.cols + 4, win.sel.c2 + 4, 12)
				readonly property var lefts: { win.rev; const l = [0]; for (let c = 0; c < lastCol; c++) l.push(l[c] + win.colW(c)); return l }
				readonly property real maxX: Math.max(0, lefts[lefts.length - 1] - (width - win.headW))
				readonly property real maxY: Math.max(0, lastRow * win.rowH - (height - win.rowH))
				readonly property int firstRow: Math.floor(sy / win.rowH)
				readonly property int nRows: Math.max(0, Math.ceil(height / win.rowH) + 1)
				readonly property var cols: { const l = []; for (let c = 0; c < lastCol; c++) if (lefts[c + 1] > sx && lefts[c] < sx + width) l.push(c); return l }
				function reveal(r, c) {
					const top = r * win.rowH, left = lefts[c] !== undefined ? lefts[c] : c * 96, w = win.colW(c)
					if (top < sy) sy = top; else if (top + win.rowH > sy + height - win.rowH) sy = top + win.rowH * 2 - height
					if (left < sx) sx = left; else if (left + w > sx + width - win.headW) sx = left + w - (width - win.headW)
					sx = Math.max(0, sx); sy = Math.max(0, sy)
				}
				function colAt(x) { const t = x - win.headW + sx; for (let c = 0; c < lastCol; c++) if (t < lefts[c + 1]) return c; return lastCol - 1 }
				function rowAt(y) { return Math.max(0, Math.floor((y - win.rowH + sy) / win.rowH)) }

				// Cells
				Item {
					x: win.headW; y: win.rowH; width: parent.width - x; height: parent.height - y; clip: true
					Repeater {
						model: view.nRows * view.cols.length
						Item {
							id: ce
							required property int index
							readonly property int r: view.firstRow + Math.floor(index / Math.max(1, view.cols.length))
							readonly property int c: view.cols[index % Math.max(1, view.cols.length)] || 0
							readonly property string v: { win.rev; return win.value(r, c) }
							x: view.lefts[c] - view.sx; y: r * win.rowH - view.sy; width: win.colW(c); height: win.rowH
							Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: win.sep }
							Rectangle { anchors.bottom: parent.bottom; height: 1; width: parent.width; color: win.sep }
							Text {
								anchors { fill: parent; leftMargin: 7; rightMargin: 7 } verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
								horizontalAlignment: win.isNumber(ce.v) ? Text.AlignRight : Text.AlignLeft
								text: ce.v; color: ce.v.startsWith("#") && ce.v.endsWith("!") || ce.v === "#NAME?" ? "#ff453a" : Theme.text
								font { family: Theme.font; weight: Font.Medium; pixelSize: 12 }
							}
						}
					}
					// Selection
					Rectangle {
						readonly property var g: win.range
						x: { win.rev; return (view.lefts[g.c0] || 0) - view.sx } y: g.r0 * win.rowH - view.sy
						width: { win.rev; return (view.lefts[g.c1 + 1] || 0) - (view.lefts[g.c0] || 0) } height: (g.r1 - g.r0 + 1) * win.rowH
						color: (g.r0 === g.r1 && g.c0 === g.c1) ? "transparent" : Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
						border { width: 2; color: Theme.accent } radius: 4
						Behavior on x { NumberAnimation { duration: 70; easing.type: Easing.OutCubic } }
						Behavior on width { NumberAnimation { duration: 70; easing.type: Easing.OutCubic } }
					}
				}
				MouseArea {
					anchors { fill: parent; leftMargin: win.headW; topMargin: win.rowH }
					acceptedButtons: Qt.LeftButton | Qt.RightButton
					onPressed: e => {
						if (win.editing) win.commit(0, 0)
						root.forceActiveFocus()
						const r = view.rowAt(e.y + win.rowH), c = view.colAt(e.x + win.headW)
						if (e.button === Qt.RightButton) { const g = win.range; if (r < g.r0 || r > g.r1 || c < g.c0 || c > g.c1) win.select(r, c); const at = mapToItem(root, e.x, e.y); win.menuAt(at.x, at.y); return }
						win.select(r, c, e.modifiers & Qt.ShiftModifier)
					}
					onPositionChanged: e => { if (e.buttons & Qt.LeftButton) win.select(view.rowAt(e.y + win.rowH), view.colAt(e.x + win.headW), true) }
					onDoubleClicked: win.begin()
					onWheel: w => {
						const dx = w.angleDelta.x !== 0 ? w.angleDelta.x : (w.modifiers & Qt.ShiftModifier) ? w.angleDelta.y : 0
						if (dx !== 0) view.sx = Math.max(0, Math.min(view.maxX, view.sx - dx * 0.8))
						else view.sy = Math.max(0, Math.min(view.maxY, view.sy - w.angleDelta.y * 0.65))
					}
				}
				// Cell editor
				Rectangle {
					visible: win.editing
					x: { win.rev; return win.headW + (view.lefts[win.sel.c] || 0) - view.sx } y: win.rowH + win.sel.r * win.rowH - view.sy
					width: Math.max(win.colW(win.sel.c), editor.contentWidth + 18); height: win.rowH; radius: 4
					color: Theme.dark ? "#22242c" : "#ffffff"; border { width: 2; color: Theme.accent } z: 5
					TextInput {
						id: editor
						anchors { fill: parent; leftMargin: 7; rightMargin: 7 } verticalAlignment: TextInput.AlignVCenter; clip: true
						color: Theme.text; selectionColor: Theme.accent; selectByMouse: true; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 }
						Keys.onPressed: e => {
							if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { win.commit(e.modifiers & Qt.ShiftModifier ? -1 : 1, 0); e.accepted = true }
							else if (e.key === Qt.Key_Tab) { win.commit(0, 1); e.accepted = true }
							else if (e.key === Qt.Key_Backtab) { win.commit(0, -1); e.accepted = true }
							else if (e.key === Qt.Key_Escape) { win.cancel(); e.accepted = true }
							else if (e.key === Qt.Key_Up) { win.commit(-1, 0); e.accepted = true }
							else if (e.key === Qt.Key_Down) { win.commit(1, 0); e.accepted = true }
						}
					}
				}
				// Column headers: click selects the column, drag the edge to resize.
				Rectangle {
					x: win.headW; width: parent.width - x; height: win.rowH; clip: true
					color: Theme.dark ? "#2a2c34" : "#eceef2"
					Repeater {
						model: view.cols.length
						Item {
							id: hc
							required property int index
							readonly property int c: view.cols[index] || 0
							x: view.lefts[c] - view.sx; width: win.colW(c); height: win.rowH
							Rectangle { anchors.fill: parent; color: hc.c >= win.range.c0 && hc.c <= win.range.c1 ? Theme.fillStrong : "transparent" }
							Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: win.sep }
							Text { anchors.centerIn: parent; text: win.colName(hc.c); color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.Bold } }
							MouseArea {
								anchors { fill: parent; rightMargin: 6 } acceptedButtons: Qt.LeftButton | Qt.RightButton
								onClicked: e => { win.commit(0, 0); win.sel = { r: 0, c: hc.c, r2: Math.max(0, win.sheet.rows - 1), c2: hc.c }; root.forceActiveFocus(); if (e.button === Qt.RightButton) { const at = mapToItem(root, e.x, e.y); win.menuAt(at.x, at.y) } }
							}
							MouseArea {
								anchors { right: parent.right; rightMargin: -5 } width: 11; height: parent.height; cursorShape: Qt.SplitHCursor
								onPositionChanged: e => { const p = mapToItem(view, e.x, e.y).x; win.sheet.widths[hc.c] = Math.max(40, p - win.headW + view.sx - view.lefts[hc.c]); win.rev++ }
							}
						}
					}
				}
				// Row headers
				Rectangle {
					y: win.rowH; width: win.headW; height: parent.height - y; clip: true
					color: Theme.dark ? "#2a2c34" : "#eceef2"
					Repeater {
						model: view.nRows
						Item {
							id: hr
							required property int index
							readonly property int r: view.firstRow + index
							y: r * win.rowH - view.sy; width: win.headW; height: win.rowH
							Rectangle { anchors.fill: parent; color: hr.r >= win.range.r0 && hr.r <= win.range.r1 ? Theme.fillStrong : "transparent" }
							Rectangle { anchors.bottom: parent.bottom; height: 1; width: parent.width; color: win.sep }
							Text { anchors.centerIn: parent; text: hr.r + 1; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
							MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: e => { win.commit(0, 0); win.sel = { r: hr.r, c: 0, r2: hr.r, c2: Math.max(0, win.sheet.cols - 1) }; root.forceActiveFocus(); if (e.button === Qt.RightButton) { const at = mapToItem(root, e.x, e.y); win.menuAt(at.x, at.y) } } }
						}
					}
				}
				Rectangle { width: win.headW; height: win.rowH; color: Theme.dark ? "#2a2c34" : "#eceef2"; MouseArea { anchors.fill: parent; onClicked: win.sel = { r: 0, c: 0, r2: Math.max(0, win.sheet.rows - 1), c2: Math.max(0, win.sheet.cols - 1) } } }
			}

			// ---- Sheet tabs and totals ----
			Item {
				id: foot
				anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 34
				Row {
					x: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 4
					Repeater {
						model: win.sheets.length
						Rectangle {
							id: tabChip
							required property int index
							height: 24; width: Math.min(160, tabText.implicitWidth + 24); radius: 12
							color: index === win.active ? Theme.fillStrong : tabm.containsMouse ? Theme.fill : "transparent"
							Text { id: tabText; anchors.centerIn: parent; width: Math.min(implicitWidth, 136); elide: Text.ElideRight; text: win.sheets[tabChip.index].name; color: Theme.text; font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold } }
							MouseArea { id: tabm; anchors.fill: parent; hoverEnabled: true; onClicked: { win.commit(0, 0); win.active = tabChip.index; win.autosize(); win.select(0, 0); root.forceActiveFocus() } }
						}
					}
				}
				Text { anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } text: win.totals; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
			}

			// ---- Find ----
			Rectangle {
				id: finder
				property bool shown: false
				anchors { right: parent.right; rightMargin: 14 } y: shown ? 52 : 36; z: 20
				opacity: shown ? 1 : 0; visible: opacity > 0.01
				Behavior on y { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
				Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
				width: 330; height: 44; radius: 22
				color: Theme.dark ? Qt.rgba(0.16, 0.165, 0.19, 0.97) : Qt.rgba(0.97, 0.975, 0.98, 0.97); border { width: 1; color: Theme.line }
				UiField { id: findField; x: 6; y: 6; width: 180; height: 32; icon: "search"; hint: "Find"; onEdited: t => win.find(t, 0); onAccepted: win.find(text, 1); Keys.onEscapePressed: { finder.shown = false; root.forceActiveFocus() } }
				Text { x: 194; anchors.verticalCenter: parent.verticalCenter; text: win.hits.length === 0 ? (findField.text === "" ? "" : "None") : (win.hitAt + 1) + " of " + win.hits.length; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
				Row {
					anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } spacing: 2
					UiTool { icon: "back"; onClicked: win.find(findField.text, -1) }
					UiTool { icon: "fwd"; onClicked: win.find(findField.text, 1) }
					UiTool { icon: "x"; onClicked: { finder.shown = false; root.forceActiveFocus() } }
				}
			}

			UiMenu { id: menu }
			UiFilePanel { id: files }
			UiSheet {
				id: closeSheet
				cardWidth: 400; cardHeight: 160
				Text { x: 20; y: 20; width: parent.width - 40; wrapMode: Text.WordWrap; text: "Save the changes to " + (win.path === "" ? "this sheet" : win.path.split("/").pop()) + "?"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.Bold } }
				Text { x: 20; y: 72; text: "Your changes are lost if you don't save them."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
				Row {
					anchors { right: parent.right; bottom: parent.bottom; margins: 16 } spacing: 8
					UiButton { text: "Don't Save"; kind: "tint"; tint: "#ff453a"; onClicked: Qt.quit() }
					UiButton { text: "Cancel"; onClicked: closeSheet.close() }
					UiButton { text: "Save"; kind: "accent"; onClicked: { closeSheet.close(); win.save(() => Qt.quit()) } }
				}
			}
		}
	}
}
