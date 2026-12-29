//@ pragma UseQApplication
//@ pragma AppId org.wacos.Terminal
import Quickshell
import Quickshell.Io
import QtQuick
import "lib/Term.js" as Term

// Terminal: tabs, profiles, scrollback, selection, find, copy and paste. The Command key (or Ctrl+Shift)
// gives the Mac shortcuts, so Ctrl itself stays free for the shell. The screen logic is lib/Term.js and
// each tab's shell runs under /usr/bin/wacos-pty.
ShellRoot {
	AppWindow {
		id: win
		title: "Terminal"
		implicitWidth: 760
		implicitHeight: 500
		minimumSize: Qt.size(380, 220)

		AppStore { id: db; name: "terminal" }
		readonly property string startFolder: Quickshell.env("WACOS_OPEN") || Quickshell.env("HOME")
		property string profileName: (db.extra || {}).profile || "Basic"
		property int fontSize: (db.extra || {}).size || 13
		function keep() { db.extra = { profile: profileName, size: fontSize }; db.save() }
		// name: background, text, cursor, then the 16 colours programs ask for by number.
		readonly property var dark16: ["#1d1f21", "#e0564c", "#3fc56b", "#d8b03a", "#4d8df6", "#c56fe0", "#3fbfd0", "#c9ccd1", "#6b7078", "#ff7b72", "#5fe38a", "#f2cc60", "#79b0ff", "#de9bf5", "#6fdcec", "#f5f6f7"]
		readonly property var light16: ["#1d1f21", "#c4322a", "#1f8f45", "#96720c", "#1f5fd0", "#9a3fb8", "#12808f", "#8a8f98", "#5d626b", "#e0453c", "#27a653", "#b08a14", "#2f74e8", "#b352d2", "#1596a8", "#ffffff"]
		readonly property var profiles: ({
			"Basic": Theme.dark ? { bg: Qt.rgba(0.11, 0.115, 0.13, 0.94), fg: "#f2f2f4", cursor: "#9aa0aa", pal: dark16 } : { bg: Qt.rgba(1, 1, 1, 0.96), fg: "#1c1c1f", cursor: "#7a7f88", pal: light16 },
			"Pro": { bg: Qt.rgba(0, 0, 0, 0.84), fg: "#f2f2f2", cursor: "#bdbdbd", pal: dark16 },
			"Homebrew": { bg: Qt.rgba(0, 0, 0, 0.9), fg: "#2efc3a", cursor: "#2efc3a", pal: dark16 },
			"Novel": { bg: "#e0dcc4", fg: "#3d2624", cursor: "#73504a", pal: light16 },
			"Ocean": { bg: "#2450b8", fg: "#ffffff", cursor: "#c8d6f5", pal: dark16 },
			"Red Sands": { bg: "#7c2820", fg: "#dccdaa", cursor: "#f0e3c2", pal: dark16 },
			"Silver Aerogel": { bg: Qt.rgba(0.58, 0.58, 0.58, 0.92), fg: "#000000", cursor: "#3a3a3a", pal: light16 }
		})
		readonly property var look: profiles[profileName] || profiles["Basic"]
		readonly property bool lightBar: profileName === "Novel" || profileName === "Silver Aerogel" || (profileName === "Basic" && !Theme.dark)
		readonly property color barInk: lightBar ? "#1c1c1f" : "#f2f2f4"

		FontMetrics { id: fm; font { family: "JetBrains Mono"; pixelSize: win.fontSize } }
		readonly property real cw: fm.advanceWidth("M")
		readonly property int lh: Math.ceil(fm.height * 1.12)

		ListModel { id: tabs }
		property int tab: 0
		property int serial: 0
		function newTab(folder) { tabs.append({ key: ++serial, folder: folder || startFolder }); tab = tabs.count - 1 }
		function closeTab(i) {
			if (tabs.count <= 1) { Qt.quit(); return }
			tabs.remove(i); tab = Math.min(tab > i ? tab - 1 : tab, tabs.count - 1)
		}
		readonly property Item session: sessions.count > tab ? sessions.itemAt(tab) : null
		Component.onCompleted: newTab(startFolder)
		Process { id: spawn }
		function launch(cmd) { spawn.command = cmd; spawn.startDetached() }
		Process {
			id: clip
			command: ["wl-paste", "-n"]
			stdout: StdioCollector { onStreamFinished: { if (text !== "" && win.session) win.session.paste(text) } }
		}

		Rectangle { anchors.fill: parent; color: win.look.bg; Behavior on color { ColorAnimation { duration: Theme.normal } } }

		Item {
			id: root
			anchors.fill: parent
			focus: true
			Keys.onPressed: e => {
				const s = win.session; if (!s || finder.input.activeFocus) return
				const m = e.modifiers, cmd = (m & Qt.MetaModifier) || ((m & Qt.ControlModifier) && (m & Qt.ShiftModifier))
				e.accepted = true
				if (cmd) {
					switch (e.key) {
					case Qt.Key_T: win.newTab(win.startFolder); return
					case Qt.Key_N: win.launch(["wacos-app", "terminal", win.startFolder]); return
					case Qt.Key_W: win.closeTab(win.tab); return
					case Qt.Key_C: s.copy(); return
					case Qt.Key_V: clip.running = true; return
					case Qt.Key_F: finder.show(); return
					case Qt.Key_K: s.clear(); return
					case Qt.Key_A: s.selectAll(); return
					case Qt.Key_Plus: case Qt.Key_Equal: win.fontSize = Math.min(32, win.fontSize + 1); win.keep(); return
					case Qt.Key_Minus: case Qt.Key_Underscore: win.fontSize = Math.max(8, win.fontSize - 1); win.keep(); return
					case Qt.Key_0: case Qt.Key_ParenRight: win.fontSize = 13; win.keep(); return
					case Qt.Key_BraceRight: case Qt.Key_BracketRight: win.tab = (win.tab + 1) % tabs.count; return
					case Qt.Key_BraceLeft: case Qt.Key_BracketLeft: win.tab = (win.tab + tabs.count - 1) % tabs.count; return
					}
					if (m & Qt.MetaModifier) return
				}
				if ((m & Qt.ShiftModifier) && (e.key === Qt.Key_PageUp || e.key === Qt.Key_PageDown)) { s.scrollBy(e.key === Qt.Key_PageUp ? s.rows - 1 : -(s.rows - 1)); return }
				if ((m & Qt.ControlModifier) && e.key === Qt.Key_Tab) { win.tab = (win.tab + 1) % tabs.count; return }
				const seq = s.keySeq(e)
				if (seq !== "") s.type(seq); else e.accepted = false
			}

			// ---- Title bar: the title, or the tabs when there are several ----
			Item {
				id: bar
				x: win.lightsWidth; width: parent.width - x; height: 40; z: 5
				Text {
					visible: tabs.count === 1
					anchors.centerIn: parent; anchors.horizontalCenterOffset: -win.lightsWidth / 2
					width: Math.min(implicitWidth, parent.width - 120); elide: Text.ElideMiddle
					text: win.session ? win.session.label + "  —  " + win.session.cols + "×" + win.session.rows : "Terminal"
					color: win.barInk; opacity: 0.85; font { family: Theme.font; pixelSize: 13; weight: Font.Bold }
				}
				Row {
					visible: tabs.count > 1
					anchors { left: parent.left; right: plus.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
					height: 28; spacing: 4
					Repeater {
						model: tabs
						Rectangle {
							id: chip
							required property int index
							readonly property Item s: sessions.count > index ? sessions.itemAt(index) : null
							width: Math.min(220, (bar.width - 60) / tabs.count - 4); height: 28; radius: 14
							color: index === win.tab ? Qt.rgba(win.barInk.r, win.barInk.g, win.barInk.b, 0.18) : cm.containsMouse ? Qt.rgba(win.barInk.r, win.barInk.g, win.barInk.b, 0.08) : "transparent"
							Behavior on color { ColorAnimation { duration: Theme.fast } }
							Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
							Text { anchors { fill: parent; leftMargin: 26; rightMargin: 12 } verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: chip.s ? chip.s.label : ""; color: win.barInk; opacity: chip.index === win.tab ? 1 : 0.7; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
							MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; onClicked: win.tab = chip.index }
							Rectangle {
								x: 5; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; radius: 9; visible: cm.containsMouse || xm.containsMouse
								color: xm.containsMouse ? Qt.rgba(win.barInk.r, win.barInk.g, win.barInk.b, 0.2) : "transparent"
								Ico { anchors.centerIn: parent; name: "x"; size: 10; color: win.barInk }
								MouseArea { id: xm; anchors.fill: parent; hoverEnabled: true; onClicked: win.closeTab(chip.index) }
							}
						}
					}
				}
				Rectangle {
					id: plus
					anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
					width: 28; height: 28; radius: 14; color: plm.containsMouse ? Qt.rgba(win.barInk.r, win.barInk.g, win.barInk.b, 0.14) : "transparent"
					Ico { anchors.centerIn: parent; name: "plus"; size: 15; color: win.barInk }
					MouseArea { id: plm; anchors.fill: parent; hoverEnabled: true; onClicked: win.newTab(win.startFolder) }
				}
			}

			// ---- One screen per tab ----
			Repeater {
				id: sessions
				model: tabs
				Item {
					id: s
					required property int index
					required property string folder
					anchors { fill: parent; topMargin: 40; leftMargin: 8; rightMargin: 4; bottomMargin: 6 }
					visible: index === win.tab
					readonly property int cols: Math.max(10, Math.floor((width - 10) / win.cw))
					readonly property int rows: Math.max(3, Math.floor(height / win.lh))
					property var term: Term.create(80, 24)
					property int offset: 0              // lines scrolled back from the bottom
					property var sel: null              // [[row, col], [row, col]] in whole-buffer rows
					property string label: "bash"
					property int tick: 0                // bumps on every change, for the cursor and scroll bar
					property int bell: 0
					property bool ended: false
					readonly property int first: term.total() - term.rows - offset + 0 * tick
					function type(t) { if (!ended) { sh.write(JSON.stringify(t) + "\n"); if (offset !== 0) { offset = 0; refresh() } } }
					function refresh() { tick++; screen.requestPaint() }
					function scrollBy(n) { offset = Math.max(0, Math.min(term.back.length, offset + n)); refresh() }
					function clear() { term.clearBuffer(); offset = 0; sel = null; refresh() }
					function selectAll() { sel = [[0, 0], [term.total() - 1, term.cols - 1]]; refresh() }
					function selected() { if (!sel) return ""; const a = order(); return term.text(a[0][0], a[0][1], a[1][0], a[1][1]) }
					function order() { const a = sel[0], b = sel[1]; return a[0] < b[0] || (a[0] === b[0] && a[1] <= b[1]) ? [a, b] : [b, a] }
					function copy() { const t = selected(); if (t !== "") win.launch(["wl-copy", "--", t]) }
					function paste(t) {
						if (term.bracketed) type("\x1b[200~" + t + "\x1b[201~")
						else if (/[\r\n]/.test(t.replace(/[\r\n]+$/, ""))) { pasteSheet.text = t; pasteSheet.open = true }
						else type(t)
					}
					function cellAt(x, y) { return [first + Math.max(0, Math.min(term.rows - 1, Math.floor(y / win.lh))), Math.max(0, Math.min(term.cols - 1, Math.floor((x - 4) / win.cw)))] }
					// What a key sends to the shell.
					function keySeq(e) {
						const m = e.modifiers, app = term.appKeys
						const mod = 1 + ((m & Qt.ShiftModifier) ? 1 : 0) + ((m & Qt.AltModifier) ? 2 : 0) + ((m & Qt.ControlModifier) ? 4 : 0)
						const arrow = c => mod > 1 ? "\x1b[1;" + mod + c : (app ? "\x1bO" : "\x1b[") + c
						const tilde = n => "\x1b[" + n + (mod > 1 ? ";" + mod : "") + "~"
						switch (e.key) {
						case Qt.Key_Return: case Qt.Key_Enter: return "\r"
						case Qt.Key_Backspace: return (m & Qt.AltModifier) ? "\x1b\x7f" : "\x7f"
						case Qt.Key_Tab: return "\t"
						case Qt.Key_Backtab: return "\x1b[Z"
						case Qt.Key_Escape: return "\x1b"
						case Qt.Key_Up: return arrow("A")
						case Qt.Key_Down: return arrow("B")
						case Qt.Key_Right: return arrow("C")
						case Qt.Key_Left: return arrow("D")
						case Qt.Key_Home: return arrow("H")
						case Qt.Key_End: return arrow("F")
						case Qt.Key_Insert: return tilde(2)
						case Qt.Key_Delete: return tilde(3)
						case Qt.Key_PageUp: return tilde(5)
						case Qt.Key_PageDown: return tilde(6)
						}
						if (e.key >= Qt.Key_F1 && e.key <= Qt.Key_F12) { const n = e.key - Qt.Key_F1; return n < 4 ? "\x1bO" + "PQRS"[n] : tilde([15, 17, 18, 19, 20, 21, 23, 24][n - 4]) }
						if ((m & Qt.ControlModifier) && !(m & Qt.ShiftModifier)) {
							if (e.key >= Qt.Key_A && e.key <= Qt.Key_Z) return String.fromCharCode(e.key - Qt.Key_A + 1)
							if (e.key === Qt.Key_Space || e.key === Qt.Key_At) return "\x00"
							if (e.key === Qt.Key_BracketLeft) return "\x1b"
							if (e.key === Qt.Key_Backslash) return "\x1c"
							if (e.key === Qt.Key_BracketRight) return "\x1d"
							if (e.key === Qt.Key_Slash || e.key === Qt.Key_Underscore) return "\x1f"
						}
						if (e.text !== "") return (m & Qt.AltModifier) ? "\x1b" + e.text : e.text
						return ""
					}
					onColsChanged: fit.restart()
					onRowsChanged: fit.restart()
					Timer { id: fit; interval: 40; onTriggered: { s.term.resize(s.cols, s.rows); if (sh.running) sh.write(JSON.stringify([s.cols, s.rows]) + "\n"); else if (!s.ended) { sh.command = ["wacos-pty", String(s.cols), String(s.rows), s.folder]; sh.running = true } s.refresh() } }
					Process {
						id: sh
						stdinEnabled: true
						stdout: SplitParser {
							onRead: line => {
								let v; try { v = JSON.parse(line) } catch (e) { return }
								if (typeof v !== "string") { s.ended = true; win.closeTab(s.index); return }
								const t = s.term
								t.write(v)
								if (t.reply !== "") { sh.write(JSON.stringify(t.reply) + "\n"); t.reply = "" }
								if (t.title !== "" && t.title !== s.label) s.label = t.title
								if (t.bell !== s.bell) { s.bell = t.bell; flashAnim.restart() }
								paintSoon.start()
							}
						}
					}
					Timer { id: paintSoon; interval: 12; onTriggered: s.refresh() }
					Connections { target: win; function onLookChanged() { s.refresh() } function onFontSizeChanged() { s.refresh() } }

					Canvas {
						id: screen
						anchors.fill: parent
						renderStrategy: Canvas.Cooperative
						onPaint: {
							const ctx = getContext("2d"), t = s.term, look = win.look, cw = win.cw, lh = win.lh
							ctx.clearRect(0, 0, width, height)
							const plain = "" + win.fontSize + "px \"JetBrains Mono\"", bold = "bold " + plain
							ctx.textBaseline = "alphabetic"
							const base = Math.round((lh + fm.ascent - fm.descent) / 2)
							const fg0 = String(look.fg)
							let selA = null, selB = null
							if (s.sel) { const o = s.order(); selA = o[0]; selB = o[1] }
							for (let r = 0; r < t.rows; r++) {
								const abs = s.first + r, l = t.at(abs); if (!l) continue
								const y = r * lh
								// Selection behind the text
								if (selA && abs >= selA[0] && abs <= selB[0]) {
									const from = abs === selA[0] ? selA[1] : 0, to = abs === selB[0] ? selB[1] : t.cols - 1
									ctx.fillStyle = Qt.rgba(0.25, 0.52, 1, 0.45)
									ctx.fillRect(4 + from * cw, y, (to - from + 1) * cw, lh)
								}
								let c = 0
								while (c < t.cols) {
									const id = l.s[c], st = t.styles[id]
									let e = c + 1
									const single = l.t[c].length !== 1 || l.t[c].charCodeAt(0) > 0x24f
									if (!single) while (e < t.cols && l.s[e] === id && l.t[e].length === 1 && l.t[e].charCodeAt(0) <= 0x24f) e++
									let fg = st.fg === -1 ? fg0 : Term.colour(st.fg, look.pal), bg = st.bg === -1 ? "" : Term.colour(st.bg, look.pal)
									if (st.inv) { const k = fg; fg = bg === "" ? String(Qt.rgba(look.bg.r, look.bg.g, look.bg.b, 1)) : bg; bg = k }
									const x = 4 + c * cw
									if (bg !== "") { ctx.fillStyle = bg; ctx.fillRect(x, y, (e - c) * cw + 0.5, lh) }
									const str = l.t.slice(c, e).join("")
									if (str.trim() !== "") {
										ctx.font = st.bold ? bold : plain
										ctx.globalAlpha = st.dim ? 0.6 : 1
										ctx.fillStyle = fg
										ctx.fillText(str, x, y + base)
										ctx.globalAlpha = 1
									}
									if (st.ul || st.strike) { ctx.fillStyle = fg; ctx.fillRect(x, st.ul ? y + base + 2 : y + lh / 2, (e - c) * cw, 1) }
									c = e
								}
							}
						}
					}
					// Cursor
					Rectangle {
						readonly property int row: s.term.y + s.offset + 0 * s.tick
						visible: s.term.cursorShown && row < s.term.rows && !s.ended && s.tick >= 0
						x: 4 + (s.term.x + 0 * s.tick) * win.cw; y: row * win.lh
						width: win.cw; height: win.lh
						color: "transparent"; border { width: 1; color: win.look.cursor }
						Rectangle {
							anchors.fill: parent; color: win.look.cursor; visible: win.dimWhenInactive !== undefined
							SequentialAnimation on opacity { loops: Animation.Infinite; running: s.visible; NumberAnimation { to: 0.75; duration: 80 } PauseAnimation { duration: 520 } NumberAnimation { to: 0.12; duration: 160; easing.type: Easing.OutCubic } PauseAnimation { duration: 440 } }
						}
					}
					// Bell: a soft flash
					Rectangle { anchors.fill: parent; color: win.barInk; opacity: 0; NumberAnimation on opacity { id: flashAnim; running: false; from: 0.16; to: 0; duration: 220; easing.type: Easing.OutCubic } }
					// Scroll bar
					Rectangle {
						visible: s.term.back.length > 0 && (s.offset > 0 || wheelFade.running) && s.tick >= 0
						anchors.right: parent.right; width: 6; radius: 3; color: Qt.rgba(win.barInk.r, win.barInk.g, win.barInk.b, 0.4)
						height: Math.max(24, parent.height * s.term.rows / s.term.total())
						y: (parent.height - height) * (1 - s.offset / Math.max(1, s.term.back.length))
					}
					Timer { id: wheelFade; interval: 900 }
					MouseArea {
						anchors.fill: parent
						acceptedButtons: Qt.LeftButton | Qt.RightButton
						cursorShape: Qt.IBeamCursor
						property var start: null
						onPressed: e => {
							root.forceActiveFocus()
							if (e.button === Qt.RightButton) {
								const at = mapToItem(root, e.x, e.y), has = s.selected() !== ""
								const more = list => () => Qt.callLater(() => menu.popup(at.x, at.y, list))
								menu.popup(at.x, at.y, [["Copy", has ? () => s.copy() : null], ["Paste", () => clip.running = true], ["Select All", () => s.selectAll()], null, ["Clear Buffer", () => s.clear()], ["Find…", () => finder.show()], null, ["New Tab", () => win.newTab(win.startFolder)], ["Close Tab", () => win.closeTab(s.index)], null,
									["Profiles…", more(Object.keys(win.profiles).map(p => [p, () => { win.profileName = p; win.keep() }, win.profileName === p]))],
									["Font Size…", more([["Bigger", () => { win.fontSize = Math.min(32, win.fontSize + 1); win.keep() }], ["Smaller", () => { win.fontSize = Math.max(8, win.fontSize - 1); win.keep() }], ["Default Font Size", () => { win.fontSize = 13; win.keep() }]])]])
								return
							}
							start = s.cellAt(e.x, e.y); s.sel = null; s.refresh()
						}
						onPositionChanged: e => { if (start && (e.buttons & Qt.LeftButton)) { s.sel = [start, s.cellAt(e.x, e.y)]; s.refresh() } }
						onDoubleClicked: e => {
							const c = s.cellAt(e.x, e.y), l = s.term.at(c[0]); if (!l) return
							let a = c[1], b = c[1]; const word = ch => /[^\s"'()\[\]{}<>|;]/.test(ch)
							if (!word(l.t[a])) return
							while (a > 0 && word(l.t[a - 1])) a--
							while (b < s.term.cols - 1 && word(l.t[b + 1])) b++
							s.sel = [[c[0], a], [c[0], b]]; start = null; s.refresh()
						}
						onWheel: w => {
							const n = Math.round(w.angleDelta.y / 40) || (w.angleDelta.y > 0 ? 1 : -1)
							if (s.term.screen !== s.term.main) { s.type((n > 0 ? (s.term.appKeys ? "\x1bOA" : "\x1b[A") : (s.term.appKeys ? "\x1bOB" : "\x1b[B")).repeat(Math.abs(n))); return }
							s.scrollBy(n); wheelFade.restart()
						}
					}
				}
			}

			// ---- Find ----
			Rectangle {
				id: finder
				property alias input: findField.input
				property var hits: []
				property int at: -1
				property bool shown: false
				function show() { shown = true; findField.input.forceActiveFocus(); findField.input.selectAll() }
				function hide() { shown = false; root.forceActiveFocus() }
				function go(step) {
					const s = win.session; if (!s) return
					hits = s.term.find(findField.text)
					if (hits.length === 0) { at = -1; s.sel = null; s.refresh(); return }
					at = at < 0 ? hits.length - 1 : (at + step + hits.length) % hits.length
					const h = hits[at]
					s.sel = [[h[0], h[1]], [h[0], h[1] + findField.text.length - 1]]
					// Bring the line into view.
					const fromBottom = s.term.total() - 1 - h[0]
					s.offset = Math.max(0, Math.min(s.term.back.length, fromBottom - Math.floor(s.term.rows / 2)))
					s.refresh()
				}
				anchors { right: parent.right; rightMargin: 14 } y: shown ? 46 : 30
				opacity: shown ? 1 : 0; visible: opacity > 0.01; z: 20
				Behavior on y { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
				Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
				width: 330; height: 44; radius: 22
				color: Theme.dark ? Qt.rgba(0.16, 0.165, 0.19, 0.96) : Qt.rgba(0.97, 0.975, 0.98, 0.96); border { width: 1; color: Theme.line }
				UiField { id: findField; x: 6; y: 6; width: 180; height: 32; icon: "search"; hint: "Find"; onEdited: { finder.at = -1; finder.go(0) } onAccepted: finder.go(-1); Keys.onEscapePressed: finder.hide() }
				Text { x: 194; anchors.verticalCenter: parent.verticalCenter; text: finder.hits.length === 0 ? (findField.text === "" ? "" : "None") : (finder.at + 1) + " of " + finder.hits.length; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
				Row {
					anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } spacing: 2
					UiTool { icon: "back"; onClicked: finder.go(-1) }
					UiTool { icon: "fwd"; onClicked: finder.go(1) }
					UiTool { icon: "x"; onClicked: finder.hide() }
				}
			}

			UiMenu { id: menu }
			UiSheet {
				id: pasteSheet
				property string text: ""
				cardWidth: 400; cardHeight: 170
				Text { x: 20; y: 18; text: "Paste " + pasteSheet.text.split(/\r?\n/).filter(l => l !== "").length + " lines?"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.Bold } }
				Text { x: 20; y: 48; width: parent.width - 40; wrapMode: Text.WordWrap; text: "Each line runs as a command as soon as it is pasted."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
				Row {
					anchors { right: parent.right; bottom: parent.bottom; margins: 16 } spacing: 8
					UiButton { text: "Cancel"; onClicked: pasteSheet.close() }
					UiButton { text: "Paste"; kind: "accent"; onClicked: { pasteSheet.close(); if (win.session) win.session.type(pasteSheet.text.replace(/\r?\n/g, "\r")) } }
				}
			}
		}
	}
}
