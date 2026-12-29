//@ pragma UseQApplication
//@ pragma AppId org.wacos.Calculator
import Quickshell
import Quickshell.Io
import QtQuick
import QtQml.Models
import "lib/Calc.js" as Calc

// Calculator: Basic, Scientific, Programmer and Convert, with a history list.
ShellRoot {
	AppStore { id: db; name: "calculator" }

	AppWindow {
		id: win
		head: 30
		title: "Calculator"
		readonly property var modes: ["Basic", "Scientific", "Programmer", "Convert"]
		property int mode: (db.extra || {}).mode || 0
		property bool history: false
		readonly property int bodyWidth: [300, 500, 336, 360][mode]
		implicitWidth: bodyWidth + (history ? 210 : 0)
		implicitHeight: mode === 2 ? 560 : 480
		minimumSize: Qt.size(implicitWidth, implicitHeight)
		maximumSize: Qt.size(implicitWidth, implicitHeight)

		function keep(key, v) { const e = Object.assign({}, db.extra || {}); e[key] = v; db.extra = e; db.save() }
		function remember(sum, result) {
			db.items = [{ sum: sum, result: result }].concat(db.items || []).slice(0, 100)
			db.save()
		}
		Process { id: clip }
		function copy(text) { clip.command = ["wl-copy", "--", text]; clip.startDetached() }

		// ---- Basic and Scientific ----
		property string expr: ""
		property string shown: "0"
		property string above: ""
		property bool fresh: false
		property bool deg: (db.extra || {}).deg !== false
		property real memory: 0
		function value() { const v = Calc.evaluate(expr || "0", deg); return isFinite(v) ? v : 0 }
		function press(k) {
			if (k === "AC" || k === "C") { expr = ""; shown = "0"; above = ""; fresh = false; return }
			if (k === "⌫") { expr = fresh ? "" : expr.slice(0, -1); fresh = false; shown = expr || "0"; return }
			if (k === "=") {
				if (expr === "") return
				const r = Calc.format(Calc.evaluate(expr, deg))
				above = expr + " ="; shown = r
				if (r !== "Error") remember(expr, r)
				expr = r === "Error" ? "" : r.replace(/^-/, "−"); fresh = true
				return
			}
			if (k === "Rad" || k === "Deg") { deg = !deg; keep("deg", deg); return }
			if (k === "mc") { memory = 0; return }
			if (k === "m+") { memory += value(); fresh = true; return }
			if (k === "m−") { memory -= value(); fresh = true; return }
			if (k === "±") { expr = Calc.negate(expr); shown = expr || "0"; fresh = false; return }
			if (k === "x²" || k === "x³") { expr = "(" + (expr || "0") + ")^" + (k === "x²" ? "2" : "3"); shown = expr; fresh = false; return }
			if (k === "1/x") { expr = "1÷(" + (expr || "0") + ")"; shown = expr; fresh = false; return }
			const op = ["+", "−", "×", "÷", "^", "%", "!", "x!", "mod", "xʸ"].indexOf(k) >= 0
			if (k === "x!") k = "!"
			if (k === "xʸ") k = "^"
			// One decimal point to a number.
			if (k === "." && !fresh && /\.\d*$/.test(expr)) return
			if (fresh && !op) expr = ""
			fresh = false
			if (op && expr === "") expr = "0"
			if (op && k !== "%" && k !== "!") expr = expr.replace(/(\+|−|×|÷|\^|mod)$/, "")
			// The recalled number takes the place of one half typed; 10ˣ starts a new factor.
			if (k === "mr") expr = expr.replace(/(\d+\.?\d*|\.\d+)$/, "") + Calc.format(memory).replace(/^-/, "−")
			else if (k === "10ˣ" && /[\d.)!%πℯ]$/.test(expr)) expr += "×10^"
			else expr += ({ "sin": "sin(", "cos": "cos(", "tan": "tan(", "sinh": "sinh(", "cosh": "cosh(", "tanh": "tanh(", "ln": "ln(", "log": "log(", "√": "√(", "e": "ℯ", "eˣ": "ℯ^", "10ˣ": "10^" })[k] || k
			shown = expr
		}

		// ---- Programmer ----
		property int num: 0
		property int stored: 0
		property string pending: ""
		property bool typing: false
		property string base: (db.extra || {}).base || "DEC"
		function prog(k) {
			const b = Calc.bases[base]
			if (k === "AC") { num = 0; stored = 0; pending = ""; typing = false; return }
			if (k === "⌫") { const t = Calc.show(num, b).slice(0, -1); num = Calc.read(t === "-" ? "" : t, b); return }
			if (k === "NOT") { num = ~num; typing = false; return }
			if (k === "±") { num = -num | 0; return }
			if (k === "=" || ["+", "−", "×", "÷", "mod", "AND", "OR", "XOR", "<<", ">>"].indexOf(k) >= 0) {
				if (pending !== "" && (typing || k === "=")) {
					const r = Calc.operate(stored, pending, num)
					if (isNaN(r)) { num = 0; pending = ""; typing = false; return }
					if (k === "=") remember(Calc.show(stored, b) + " " + pending + " " + Calc.show(num, b) + " (" + base + ")", Calc.show(r, b))
					num = r
				}
				stored = num; pending = k === "=" ? "" : k; typing = false
				return
			}
			if (k.split("").some(c => isNaN(parseInt(c, b)))) return
			const t = (typing ? Calc.show(num, b) : "") + k
			const n = parseInt(t, b)
			if (n > (b === 10 ? 2147483647 : 4294967295)) return
			num = n | 0; typing = true
		}

		// ---- Convert ----
		property string kind: (db.extra || {}).kind || "Length"
		property string from: (db.extra || {}).from || "m"
		property string to: (db.extra || {}).to || "ft"
		property string amount: "1"
		property var rates: null
		property bool live: !!(db.extra || {}).live   // exchange rates from the internet: off until switched on
		property string rateNote: ""
		function unitsOf(k) { return Object.keys(Calc.units[k]) }
		function setKind(k) {
			kind = k; const u = unitsOf(k); from = u[0]; to = u[1]; keep("kind", k); keep("from", from); keep("to", to)
			if (k === "Currency") fetchRates()
		}
		function type(k) {
			if (k === "C") amount = "0"
			else if (k === "⌫") amount = amount.slice(0, -1).replace(/^-?$/, "0")
			else if (k === "±") amount = amount.startsWith("-") ? amount.slice(1) : "-" + amount
			else if (k === "⇅") { const f = from; from = to; to = f; keep("from", from); keep("to", to) }
			else if (k === ".") { if (amount.indexOf(".") < 0) amount += "." }
			else if (/^[0-9]$/.test(k) && amount.length < 15) amount = amount === "0" ? k : amount === "-0" ? "-" + k : amount + k
		}
		readonly property string converted: {
			const r = Calc.convert(kind, Number(amount), from, to, rates)
			return isFinite(r) ? Calc.format(r) : "–"
		}
		function fetchRates() {
			if (!live) return
			rateNote = "Getting rates…"
			const x = new XMLHttpRequest()
			x.onreadystatechange = () => {
				if (x.readyState !== XMLHttpRequest.DONE) return
				try {
					const v = JSON.parse(x.responseText)
					if (!v.rates.USD) throw 0
					win.rates = v.rates
					win.rateNote = "Rates of " + String(v.time_last_update_utc).slice(0, 16) + ", from exchangerate-api.com"
				} catch (e) { win.rateNote = "Could not get exchange rates" }
			}
			x.open("GET", "https://open.er-api.com/v6/latest/USD")
			x.send()
		}
		Component.onCompleted: if (kind === "Currency") fetchRates()

		component Key: Rectangle {
			id: key
			property string label: ""
			property bool lit: false
			property bool dim: false
			signal hit()
			readonly property bool op: ["÷", "×", "−", "+", "="].indexOf(label) >= 0
			readonly property bool digit: /^[0-9.A-F]$/.test(label)
			radius: height / 2
			opacity: dim ? 0.3 : 1
			color: lit ? "#ffffff" : op ? (ma.pressed ? "#ffb84d" : "#ff9f0a") : digit ? (ma.pressed ? Theme.fillStrong : Theme.fill) : (ma.pressed ? Theme.fill : Theme.fillStrong)
			Behavior on color { ColorAnimation { duration: 90 } }
			Text { anchors.centerIn: parent; text: key.label; color: key.lit ? "#ff9f0a" : key.op ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: key.label.length > 1 ? 13 : 19; weight: Font.DemiBold } }
			MouseArea { id: ma; anchors.fill: parent; enabled: !key.dim; onClicked: key.hit() }
		}
		component Big: Text {
			horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignBottom
			color: Theme.text
			fontSizeMode: Text.HorizontalFit; minimumPixelSize: 14
			font { family: Theme.font; pixelSize: 42; weight: Font.Light; features: { "tnum": 1 } }
		}

		Item {
			anchors.fill: parent
			focus: true
			Shortcut { sequences: [StandardKey.Copy]; onActivated: win.copy(win.mode === 3 ? win.converted : win.mode === 2 ? Calc.show(win.num, Calc.bases[win.base]) : win.shown) }
			Instantiator {
				model: 4
				delegate: Shortcut { required property int index; sequence: "Ctrl+" + (index + 1); onActivated: { win.mode = index; win.keep("mode", index) } }
			}
			Keys.onPressed: e => {
				const map = { "*": "×", "/": "÷", "-": "−", "+": "+", "%": "%", ".": ".", "(": "(", ")": ")", "^": "^", "!": "!" }
				const k = (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.text === "=") ? "="
					: e.key === Qt.Key_Backspace ? "⌫" : e.key === Qt.Key_Escape ? "AC"
					: /^[0-9]$/.test(e.text) ? e.text : map[e.text] || (win.mode === 2 && /^[a-fA-F]$/.test(e.text) ? e.text.toUpperCase() : "")
				if (e.modifiers & Qt.ControlModifier) return
				else if (k === "") return
				else if (win.mode === 3) win.type(k === "AC" ? "C" : k)
				else if (win.mode === 2) win.prog(k)
				else win.press(k)
				e.accepted = true
			}

			Item {
				id: main
				width: win.bodyWidth; height: parent.height
				UiSeg {
					anchors.horizontalCenter: parent.horizontalCenter
					y: 8; segHeight: 24; pad: 9; fontSize: 11
					model: win.mode === 0 ? ["Basic", "Science", "Prog.", "Convert"] : win.modes
					current: win.mode
					onPicked: i => { win.mode = i; win.keep("mode", i); current = Qt.binding(() => win.mode) }
				}

				// ---- Display ----
				Item {
					visible: win.mode < 2
					x: 20; y: 38; width: parent.width - 40; height: 90
					Text { width: parent.width; y: 4; horizontalAlignment: Text.AlignRight; elide: Text.ElideLeft; text: win.above; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
					Big { y: 24; width: parent.width; height: 62; text: win.shown }
					Text { y: 26; visible: win.mode === 1 && win.memory !== 0; text: "M"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
				}
				Grid {
					visible: win.mode < 2
					anchors { bottom: parent.bottom; bottomMargin: 14; horizontalCenter: parent.horizontalCenter }
					columns: win.mode === 1 ? 8 : 4
					spacing: 6
					readonly property var basic: ["AC", "⌫", "%", "÷", "7", "8", "9", "×", "4", "5", "6", "−", "1", "2", "3", "+", "±", "0", ".", "="]
					readonly property var extra: ["(", ")", "mc", "m+", "x²", "x³", "m−", "mr", "xʸ", "√", "1/x", "x!", "sin", "cos", "tan", "π", win.deg ? "Deg" : "Rad", "ln", "log", "e"]
					readonly property var more: ["sinh", "cosh", "tanh", "eˣ", "10ˣ"]
					readonly property var shownKeys: win.mode === 1 ? scienceKeys : basic
					readonly property var scienceKeys: {
						const out = []
						for (let r = 0; r < 5; r++) { for (let c = 0; c < 4; c++) out.push(extra[r * 4 + c]); for (let c = 0; c < 4; c++) out.push(basic[r * 4 + c]) }
						return out.concat(more)
					}
					Repeater {
						model: parent.shownKeys
						Key {
							required property string modelData
							width: win.mode === 1 ? 54 : 64; height: win.mode === 1 ? 44 : 56
							label: modelData
							onHit: win.press(modelData)
						}
					}
				}

				// ---- Programmer ----
				Item {
					anchors.fill: parent
					visible: win.mode === 2
					Text { x: 20; width: parent.width - 40; y: 44; horizontalAlignment: Text.AlignRight; text: win.pending !== "" ? Calc.show(win.stored, Calc.bases[win.base]) + " " + win.pending : " "; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
					Big { x: 20; y: 62; width: parent.width - 40; height: 52; text: Calc.show(win.num, Calc.bases[win.base]) }
					Column {
						x: 12; y: 122; width: parent.width - 24
						Repeater {
							model: ["HEX", "DEC", "OCT", "BIN"]
							Rectangle {
								id: br
								required property string modelData
								width: parent.width; height: 24; radius: 12
								color: win.base === modelData ? Theme.fill : "transparent"
								Text { x: 10; anchors.verticalCenter: parent.verticalCenter; text: br.modelData; color: win.base === br.modelData ? "#ff9f0a" : Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.ExtraBold } }
								Text { x: 50; width: parent.width - 60; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 8; text: Calc.show(win.num, Calc.bases[br.modelData]); color: Theme.text; font { family: "monospace"; pixelSize: 12 } }
								MouseArea { anchors.fill: parent; onClicked: { win.base = br.modelData; win.typing = false; win.keep("base", br.modelData) } }
							}
						}
					}
					Flow {
						anchors { bottom: parent.bottom; bottomMargin: 12; horizontalCenter: parent.horizontalCenter }
						width: 5 * 58 + 4 * 6; spacing: 6
						Repeater {
							model: ["AND", "OR", "XOR", "mod", "±",
								"D", "E", "F", "<<", ">>",
								"A", "B", "C", "AC", "⌫",
								"7", "8", "9", "NOT", "÷",
								"4", "5", "6", "00", "×",
								"1", "2", "3", "FF", "−",
								"0", "+", "="]
							Key {
								required property string modelData
								width: modelData === "0" ? 3 * 58 + 2 * 6 : 58; height: 34
								label: modelData
								lit: win.pending === modelData && !win.typing
								dim: /^[0-9A-F]$/.test(modelData) && parseInt(modelData, 16) >= Calc.bases[win.base] || modelData === "FF" && Calc.bases[win.base] !== 16
								onHit: win.prog(modelData)
							}
						}
					}
				}

				// ---- Convert ----
				Item {
					anchors.fill: parent
					visible: win.mode === 3
					component Pick: UiButton {
						property var choices: []
						property string value: ""
						signal chose(string v)
						text: value + "  ▾"; height: 28; fontSize: 12
						onClicked: { const p = mapToItem(menu, 0, height + 4); menu.popup(p.x, p.y, choices.map(c => [c, () => chose(c), c === value])) }
					}
					Pick { anchors.horizontalCenter: parent.horizontalCenter; y: 44; choices: Object.keys(Calc.units); value: win.kind; onChose: v => win.setKind(v) }
					Rectangle {
						x: 14; y: 80; width: parent.width - 28; height: 132; radius: 22; color: win.card
						Pick { x: 12; y: 18; choices: win.unitsOf(win.kind); value: win.from; onChose: v => { win.from = v; win.keep("from", v) } }
						Big { anchors { right: parent.right; rightMargin: 16 } y: 8; width: parent.width - 130; height: 50; text: win.amount; font.pixelSize: 32 }
						Rectangle { x: 16; y: 65; width: parent.width - 32; height: 1; color: win.sep }
						Pick { x: 12; y: 86; choices: win.unitsOf(win.kind); value: win.to; onChose: v => { win.to = v; win.keep("to", v) } }
						Big { anchors { right: parent.right; rightMargin: 16 } y: 74; width: parent.width - 130; height: 50; text: win.converted; font.pixelSize: 32; color: "#ff9f0a" }
					}
					Item {
						x: 18; y: 218; width: parent.width - 36; height: 30; visible: win.kind === "Currency"
						Text { width: parent.width - 52; anchors.verticalCenter: parent.verticalCenter; wrapMode: Text.WordWrap; text: win.live ? win.rateNote : "Get exchange rates from the internet"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
						UiSwitch { anchors { right: parent.right; verticalCenter: parent.verticalCenter } on: win.live; onToggled: v => { win.live = v; win.keep("live", v); if (v) win.fetchRates(); else win.rates = null } }
					}
					Grid {
						anchors { bottom: parent.bottom; bottomMargin: 12; horizontalCenter: parent.horizontalCenter }
						columns: 4; spacing: 6
						Repeater {
							model: ["7", "8", "9", "⌫", "4", "5", "6", "C", "1", "2", "3", "⇅", "±", "0", "."]
							Key {
								required property string modelData
								width: 76; height: 42
								label: modelData
								onHit: win.type(modelData)
							}
						}
					}
				}
			}

			// ---- History ----
			Item {
				x: win.bodyWidth; width: 210; height: parent.height
				visible: win.history
				Rectangle { width: 1; height: parent.height; color: win.sep }
				Text { x: 14; y: 12; text: "History"; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.ExtraBold } }
				UiButton { anchors { right: parent.right; rightMargin: 10 } y: 6; text: "Clear"; height: 26; fontSize: 11; enabled: (db.items || []).length > 0; onClicked: { db.items = []; db.save() } }
				Text { anchors.centerIn: parent; visible: (db.items || []).length === 0; text: "No sums yet"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
				ListView {
					anchors { fill: parent; topMargin: 40; leftMargin: 8; rightMargin: 8; bottomMargin: 8 }
					clip: true; model: db.items || []
					delegate: Rectangle {
						id: hr
						required property var modelData
						width: ListView.view.width; height: 46; radius: 16
						color: hm.containsMouse ? Theme.fill : "transparent"
						Text { x: 10; y: 6; width: parent.width - 20; horizontalAlignment: Text.AlignRight; elide: Text.ElideLeft; text: hr.modelData.sum; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
						Text { x: 10; y: 22; width: parent.width - 20; horizontalAlignment: Text.AlignRight; elide: Text.ElideLeft; text: hr.modelData.result; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 15 } }
						MouseArea {
							id: hm
							anchors.fill: parent; hoverEnabled: true
							onClicked: { if (win.mode > 1) win.copy(hr.modelData.result); else { win.expr = hr.modelData.result.replace(/^-/, "−"); win.shown = win.expr; win.above = hr.modelData.sum + " ="; win.fresh = true } }
						}
					}
				}
			}
			UiTool { x: parent.width - width - 8; y: -29; icon: "sidebar"; onClicked: win.history = !win.history }
			UiMenu { id: menu }
		}
	}
}
