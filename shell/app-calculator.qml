//@ pragma UseQApplication
//@ pragma AppId org.wacos.Calculator
import Quickshell
import QtQuick

// Calculator: basic and scientific keys.
ShellRoot {
	AppWindow {
		id: win
		head: 30
		title: "Calculator"
		property bool science: false
		implicitWidth: science ? 470 : 250
		implicitHeight: 440
		minimumSize: Qt.size(implicitWidth, 440)
		maximumSize: Qt.size(implicitWidth, 440)

		property string expr: ""
		property string shown: "0"
		property bool fresh: true

		function evaluate(text) {
			// Only digits, operators, brackets and the function names below ever reach here.
			let s = text.replace(/×/g, "*").replace(/÷/g, "/").replace(/−/g, "-").replace(/π/g, "Math.PI")
				.replace(/√\(/g, "Math.sqrt(").replace(/\^/g, "**")
				.replace(/\b(sin|cos|tan|log|ln)\(/g, (m, f) => f === "ln" ? "Math.log(" : f === "log" ? "Math.log10(" : "Math." + f + "(")
			s = s.replace(/(\d+(?:\.\d+)?)%/g, "($1/100)")
			if (!/^[0-9+\-*/().\sA-Za-z]*$/.test(s)) return NaN
			const open = (s.match(/\(/g) || []).length - (s.match(/\)/g) || []).length
			for (let i = 0; i < open; i++) s += ")"
			try { return Function("return (" + s + ")")() } catch (e) { return NaN }
		}
		function format(v) {
			if (typeof v !== "number" || !isFinite(v)) return "Error"
			const r = Number(v.toPrecision(12))
			return Math.abs(r) >= 1e12 || (Math.abs(r) < 1e-9 && r !== 0) ? r.toExponential(6) : String(r)
		}
		function press(k) {
			if (k === "C") { expr = ""; shown = "0"; fresh = true; return }
			if (k === "⌫") { expr = expr.slice(0, -1); shown = expr || "0"; return }
			if (k === "=") {
				if (expr === "") return
				shown = format(evaluate(expr)); expr = shown === "Error" ? "" : shown; fresh = true; return
			}
			if (k === "±") { expr = expr.startsWith("−") ? expr.slice(1) : "−" + expr; shown = expr || "0"; return }
			const isOp = "+−×÷^".indexOf(k) >= 0
			if (fresh && !isOp && k !== "%") expr = ""
			fresh = false
			if (isOp && expr === "") expr = "0"
			if (isOp && "+−×÷^".indexOf(expr.slice(-1)) >= 0) expr = expr.slice(0, -1)
			expr += ["sin", "cos", "tan", "log", "ln", "√"].indexOf(k) >= 0 ? k + "(" : k
			shown = expr
		}

		Item {
			anchors.fill: parent
			focus: true
			Keys.onPressed: e => {
				const map = { "*": "×", "/": "÷", "-": "−", "+": "+", "%": "%", ".": ".", "(": "(", ")": ")", "^": "^" }
				if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.text === "=") win.press("=")
				else if (e.key === Qt.Key_Backspace) win.press("⌫")
				else if (e.key === Qt.Key_Escape) win.press("C")
				else if (/^[0-9]$/.test(e.text)) win.press(e.text)
				else if (map[e.text]) win.press(map[e.text])
			}

			// Mode tabs
			Row {
				x: 12; y: 10; spacing: 2
				Repeater {
					model: ["Basic", "Science"]
					Rectangle {
						required property string modelData
						required property int index
						readonly property bool on: (index === 1) === win.science
						width: tabText.implicitWidth + 22; height: 24; radius: 12
						color: on ? Theme.fillStrong : "transparent"
						Text { id: tabText; anchors.centerIn: parent; text: parent.modelData; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Medium } }
						MouseArea { anchors.fill: parent; onClicked: win.science = parent.index === 1 }
					}
				}
			}

			Text {
				anchors { right: parent.right; rightMargin: 20; left: parent.left; leftMargin: 20 }
				y: 58; height: 60
				text: win.shown
				color: Theme.text
				horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignBottom
				fontSizeMode: Text.HorizontalFit; minimumPixelSize: 16
				font { family: Theme.font; pixelSize: 44; weight: Font.Light }
			}

			Grid {
				id: keys
				anchors { bottom: parent.bottom; bottomMargin: 12; horizontalCenter: parent.horizontalCenter }
				columns: win.science ? 8 : 4
				spacing: 6
				readonly property var basic: ["C", "(", ")", "÷", "7", "8", "9", "×", "4", "5", "6", "−", "1", "2", "3", "+", "0", ".", "%", "="]
				readonly property var extra: ["sin", "cos", "tan", "⌫", "ln", "log", "√", "^", "π", "±", "(", ")", "", "", "", "", "", "", "", ""]
				readonly property var all: {
					if (!win.science) return basic
					const out = []
					for (let r = 0; r < 5; r++) { for (let c = 0; c < 4; c++) out.push(extra[r * 4 + c]); for (let c = 0; c < 4; c++) out.push(basic[r * 4 + c]) }
					return out
				}
				Repeater {
					model: keys.all
					Rectangle {
						id: key
						required property string modelData
						readonly property bool op: "÷×−+=".indexOf(modelData) >= 0 && modelData !== ""
						readonly property bool digit: /^[0-9.]$/.test(modelData)
						width: 52; height: 46; radius: 23
						visible: modelData !== ""
						color: op ? (kma.pressed ? "#ffb84d" : "#ff9f0a") : digit ? (kma.pressed ? Theme.fillStrong : Theme.fill) : (kma.pressed ? Theme.fill : Theme.fillStrong)
						Text { anchors.centerIn: parent; text: key.modelData; color: key.op ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: key.modelData.length > 1 ? 14 : 19; weight: Font.Medium } }
						MouseArea { id: kma; anchors.fill: parent; onClicked: win.press(key.modelData) }
					}
				}
			}
		}
	}
}
