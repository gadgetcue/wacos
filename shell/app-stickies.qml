//@ pragma UseQApplication
//@ pragma AppId org.wacos.Stickies
import Quickshell
import Quickshell.Io
import QtQuick

// Stickies: each note is its own small coloured window with rich text, lists and check boxes.
// The notes are kept in ~/.local/share/wacos/stickies.json, which Notes also reads and may edit:
//   { items: [{ id, text, tint, at, html?, x, y, w, h }], extra: {} }
// A change made elsewhere to a note's text wins over the saved formatting.
ShellRoot {
	id: app
	readonly property var tints: [["Yellow", "#ffd60a"], ["Blue", "#5ac8fa"], ["Green", "#63da38"], ["Pink", "#ff6482"], ["Purple", "#bf5af2"], ["Gray", "#98989d"]]
	property var notes: []
	property var extra: ({})
	property var ids: []
	property bool ready: false
	property string lastWritten: ""

	function note(id) { return notes.find(n => n.id === id) }
	function sync() {
		const now = notes.map(n => n.id)
		if (now.join() !== ids.join()) ids = now
	}
	function read(text) {
		if (text === lastWritten) return
		let d = null; try { d = JSON.parse(text) } catch (e) {}
		// The sticky-note widget numbered its notes; windows here look them up by text.
		notes = d && Array.isArray(d.items) ? d.items.map(n => typeof n.id === "string" ? n : Object.assign({}, n, { id: String(n.id) })) : []
		extra = d && d.extra ? d.extra : {}
		sync()
	}
	function write() {
		lastWritten = JSON.stringify({ items: notes, extra: extra }, null, 1)
		file.setText(lastWritten)
	}
	function change(id, fields) {
		let found = false
		notes = notes.map(n => { if (n.id !== id) return n; found = true; return Object.assign({}, n, fields) })
		if (found) save.restart()
	}
	function add(tint) {
		const n = { id: "s" + Date.now(), text: "", tint: tint || "#ffd60a", at: Date.now(), x: 0, y: 0, w: 260, h: 240 }
		notes = notes.concat([n]); sync(); write()
	}
	function remove(id) {
		notes = notes.filter(n => n.id !== id); sync(); write()
		if (notes.length === 0) Qt.quit()
	}
	Timer { id: save; interval: 400; onTriggered: app.write() }
	Process { id: spawn }
	function launch(cmd) { spawn.command = cmd; spawn.startDetached() }

	FileView {
		id: file
		path: (Quickshell.env("XDG_DATA_HOME") || (Quickshell.env("HOME") + "/.local/share")) + "/wacos/stickies.json"
		blockLoading: true
		watchChanges: true
		printErrors: false
		onFileChanged: reload()
		onLoaded: if (app.ready) app.read(text())
	}
	Component.onCompleted: {
		read(file.text())
		ready = true
		if (notes.length === 0) add()
	}

	Variants {
		model: app.ids
		FloatingWindow {
			id: win
			required property var modelData
			readonly property string nid: modelData
			readonly property var note: app.notes.find(n => n.id === nid) || null
			readonly property color tint: note ? note.tint || "#ffd60a" : "#ffd60a"
			readonly property color paper: Theme.dark ? Qt.darker(Qt.tint("#ffffff", Qt.rgba(tint.r, tint.g, tint.b, 0.75)), 1.0) : Qt.tint("#ffffff", Qt.rgba(tint.r, tint.g, tint.b, 0.55))
			readonly property color ink: "#1d1d1f"
			property string lastText: ""
			property bool loading: false
			title: note && note.text.trim() !== "" ? note.text.trim().split("\n")[0].slice(0, 40) : "Sticky"
			implicitWidth: note ? note.w || 260 : 260
			implicitHeight: note ? note.h || 240 : 240
			minimumSize: Qt.size(180, 130)
			color: "transparent"
			visible: true
			onClosed: Qt.callLater(() => { if (win.note) app.write() })
			onWidthChanged: if (app.ready && width > 100) sizeSave.restart()
			onHeightChanged: if (app.ready && height > 100) sizeSave.restart()
			Timer { id: sizeSave; interval: 500; onTriggered: if (win.note && (win.note.w !== win.width || win.note.h !== win.height)) app.change(win.nid, { w: win.width, h: win.height }) }

			function refresh() {
				if (!note) return
				const plain = edit.getText(0, edit.length).replace(/\u2029|\u2028/g, "\n")
				if (note.text === plain && lastText !== "") return
				loading = true
				if (note.html && note.textFrom === note.text) edit.text = note.html
				else { edit.text = ""; edit.insert(0, note.text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/\n/g, "<br>")) }
				lastText = note.text || " "
				loading = false
			}
			onNoteChanged: if (!edit.activeFocus || (note && note.text !== lastText.trim())) refresh()
			Component.onCompleted: { refresh(); edit.forceActiveFocus() }

			function stash() {
				if (loading || !note) return
				const plain = edit.getText(0, edit.length).replace(/\u2029|\u2028/g, "\n")
				if (plain === note.text) { app.change(nid, { html: edit.text, textFrom: plain }); return }
				lastText = plain || " "
				app.change(nid, { text: plain, html: edit.text, textFrom: plain, at: Date.now() })
			}
			function toggle(what) {
				const f = edit.cursorSelection.font
				if (what === "bold") f.bold = !f.bold
				else if (what === "italic") f.italic = !f.italic
				else if (what === "underline") f.underline = !f.underline
				else f.strikeout = !f.strikeout
				edit.cursorSelection.font = f; edit.forceActiveFocus(); stash()
			}
			function resize(by) { const f = edit.cursorSelection.font; f.pixelSize = Math.max(10, Math.min(40, f.pixelSize + by)); edit.cursorSelection.font = f; edit.forceActiveFocus(); stash() }
			// A mark at the start of each selected line: bullets, numbers or check boxes; taken off if all have it.
			function list(kind) {
				const text = edit.getText(0, edit.length).replace(/\u2029|\u2028/g, "\n")
				const a = text.lastIndexOf("\n", Math.max(0, edit.selectionStart - 1)) + 1
				let b = text.indexOf("\n", edit.selectionEnd); if (b < 0) b = text.length
				const starts = [a]; for (let i = a; i < b; i++) if (text[i] === "\n") starts.push(i + 1)
				const re = kind === "bullet" ? /^• / : kind === "number" ? /^\d+\. / : /^[☐☑] /
				const marks = starts.map(s => re.exec(text.slice(s, s + 6)))
				const all = marks.every(m => m)
				for (let i = starts.length - 1; i >= 0; i--) {
					if (all) edit.remove(starts[i], starts[i] + marks[i][0].length)
					else if (!marks[i]) edit.insert(starts[i], kind === "bullet" ? "• " : kind === "number" ? (i + 1) + ". " : "☐ ")
				}
				edit.forceActiveFocus(); stash()
			}
			function send() {
				const t = edit.getText(0, edit.length).replace(/\u2029|\u2028/g, "\n")
				if (t.trim() !== "") app.launch(["wacos-note", "add", t])
			}
			function close() { if (note && note.text.trim() === "") app.remove(nid); else ask.shown = true }

			Rectangle {
				id: card
				anchors.fill: parent
				radius: 14
				color: win.paper
				Behavior on color { ColorAnimation { duration: Theme.normal } }
				scale: 0.96; opacity: 0
				Component.onCompleted: { scale = 1; opacity = 1 }
				Behavior on scale { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
				Behavior on opacity { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
				HoverHandler { id: over }

				Item {
					id: top
					width: parent.width; height: 34
					MouseArea { anchors.fill: parent; onPressed: win.startSystemMove() }
					Rectangle {
						x: 12; anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; radius: 7; color: "#ff5f57"; border { width: 0.75; color: "#e0443e" }
						Ico { anchors.centerIn: parent; name: "x"; size: 8; stroke: 2.6; color: "#4d0000"; visible: over.hovered }
						MouseArea { anchors { fill: parent; margins: -4 } onClicked: win.close() }
					}
					Row {
						anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } spacing: 2
						opacity: over.hovered ? 1 : 0.0
						Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
						Rectangle {
							width: 24; height: 24; radius: 12; color: cm.containsMouse ? Qt.rgba(0, 0, 0, 0.1) : "transparent"
							Rectangle { anchors.centerIn: parent; width: 13; height: 13; radius: 7; color: win.tint; border { width: 1; color: Qt.rgba(0, 0, 0, 0.3) } }
							MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; onClicked: { const at = mapToItem(card, 0, height + 4); menu.popup(at.x - 120, at.y, app.tints.map(t => [t[0], () => app.change(win.nid, { tint: t[1] }), win.note && win.note.tint === t[1]])) } }
						}
						Repeater {
							model: [["share", () => win.send()], ["plus", () => app.add(win.note ? win.note.tint : "")]]
							Rectangle {
								required property var modelData
								width: 24; height: 24; radius: 12; color: bm.containsMouse ? Qt.rgba(0, 0, 0, 0.1) : "transparent"
								Ico { anchors.centerIn: parent; name: modelData[0]; size: 14; color: win.ink }
								MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; onClicked: modelData[1]() }
							}
						}
					}
				}
				Flickable {
					id: flick
					anchors { fill: parent; topMargin: 34; leftMargin: 14; rightMargin: 14; bottomMargin: 36 }
					contentHeight: edit.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
					interactive: false
					function follow(r) { if (r.y < contentY) contentY = r.y; else if (r.y + r.height > contentY + height) contentY = r.y + r.height - height }
					WheelHandler { onWheel: w => flick.contentY = Math.max(0, Math.min(Math.max(0, flick.contentHeight - flick.height), flick.contentY - w.angleDelta.y * 0.5)) }
					TextEdit {
						id: edit
						width: flick.width; height: Math.max(flick.height, implicitHeight)
						textFormat: TextEdit.RichText
						wrapMode: TextEdit.Wrap
						selectByMouse: true
						color: win.ink; selectionColor: Qt.rgba(0, 0.35, 0.9, 0.3); selectedTextColor: win.ink
						font { family: Theme.font; weight: Font.Medium; pixelSize: 14 }
						onTextChanged: win.stash()
						onCursorRectangleChanged: flick.follow(cursorRectangle)
						Keys.onPressed: e => {
							const cmd = e.modifiers & (Qt.ControlModifier | Qt.MetaModifier)
							if (!cmd) return
							if (e.key === Qt.Key_B) win.toggle("bold")
							else if (e.key === Qt.Key_I) win.toggle("italic")
							else if (e.key === Qt.Key_U) win.toggle("underline")
							else if (e.key === Qt.Key_N) app.add(win.note ? win.note.tint : "")
							else if (e.key === Qt.Key_W) win.close()
							else if (e.key === Qt.Key_Q) { app.write(); Qt.quit() }
							else if (e.key === Qt.Key_Plus || e.key === Qt.Key_Equal) win.resize(1)
							else if (e.key === Qt.Key_Minus) win.resize(-1)
							else return
							e.accepted = true
						}
						// A click on a check box ticks it.
						TapHandler {
							onTapped: p => {
								const at = edit.positionAt(p.position.x, p.position.y)
								for (const i of [at, at - 1]) {
									const ch = edit.getText(i, i + 1)
									if (ch === "☐" || ch === "☑") { edit.remove(i, i + 1); edit.insert(i, ch === "☐" ? "☑" : "☐"); win.stash(); return }
								}
							}
						}
					}
				}
				// Formatting bar, while the pointer is over the note.
				Rectangle {
					anchors { bottom: parent.bottom; bottomMargin: 6; horizontalCenter: parent.horizontalCenter }
					width: tools.width + 12; height: 28; radius: 14; color: Qt.rgba(0, 0, 0, 0.07)
					opacity: over.hovered ? 1 : 0; visible: opacity > 0.01
					Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
					Row {
						id: tools
						x: 6; y: 2; spacing: 1
						Repeater {
							model: win.width < 250 ? [["bold", () => win.toggle("bold")], ["italic", () => win.toggle("italic")], ["bullets", () => win.list("bullet")], ["check", () => win.list("check")]]
								: [["bold", () => win.toggle("bold")], ["italic", () => win.toggle("italic")], ["underline", () => win.toggle("underline")], ["strike", () => win.toggle("strike")], ["bullets", () => win.list("bullet")], ["list", () => win.list("number")], ["check", () => win.list("check")], ["minus", () => win.resize(-1)], ["plus", () => win.resize(1)]]
							Rectangle {
								required property var modelData
								width: 24; height: 24; radius: 12; color: tm.containsMouse ? Qt.rgba(0, 0, 0, 0.1) : "transparent"
								Ico { anchors.centerIn: parent; name: modelData[0]; size: 13; color: win.ink }
								MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: modelData[1]() }
							}
						}
					}
				}
				UiMenu { id: menu }
				// Closing a note with writing in it deletes it, so ask.
				Rectangle {
					id: ask
					property bool shown: false
					anchors.fill: parent; radius: 14; color: Qt.rgba(0, 0, 0, 0.35)
					opacity: shown ? 1 : 0; visible: opacity > 0.01; z: 20
					Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
					MouseArea { anchors.fill: parent }
					Rectangle {
						anchors.centerIn: parent; width: Math.min(parent.width - 20, 220); height: 120; radius: 20
						color: Theme.dark ? "#2a2c34" : "#ffffff"
						scale: ask.shown ? 1 : 0.95
						Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
						Text { x: 14; y: 16; width: parent.width - 28; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; text: "Delete this sticky note?"; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.Bold } }
						Row {
							anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 } spacing: 8
							UiButton { text: "Cancel"; height: 30; onClicked: ask.shown = false }
							UiButton { text: "Delete"; kind: "tint"; tint: "#ff453a"; height: 30; onClicked: app.remove(win.nid) }
						}
					}
				}
			}
		}
	}
}
