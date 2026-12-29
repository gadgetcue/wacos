//@ pragma UseQApplication
//@ pragma AppId org.wacos.TextEdit
import Quickshell
import Quickshell.Io
import QtQuick

// TextEdit: rich and plain text documents with a format bar, find and replace, autosave of saved
// documents, and export to PDF. Rich text is kept as HTML (.html), plain text as .txt or .md.
ShellRoot {
	AppWindow {
		id: win
		readonly property string fileName: path === "" ? "Untitled" : path.split("/").pop()
		title: fileName + (edit.textDocument.modified ? " — Edited" : "")
		implicitWidth: 820
		implicitHeight: 640
		minimumSize: Qt.size(520, 320)
		quitOnClose: false
		// Closed by the compositor the window is already gone, so it is shown again to ask; otherwise the app would
		// stay running unseen and could not be opened again. A saved file that was emptied is a change too.
		onShut: if (edit.textDocument.modified && (edit.length > 0 || path !== "")) { reopen(); closeSheet.open = true } else Qt.quit()

		property string path: ""
		property bool rich: true
		property bool wrapPage: Prefs.opt("textedit-page", false)
		property real zoom: 1
		property bool findShown: false
		readonly property var families: ["Inter Variable", "Noto Serif", "Noto Sans", "JetBrains Mono"]
		readonly property var inks: ["#1c1c1f", "#f5f5f7", "#ff453a", "#ff9f0a", "#ffd60a", "#30d158", "#3b8dff", "#b46bff"]
		readonly property color paper: wrapPage ? "#ffffff" : "transparent"
		readonly property color ink: wrapPage ? "#1c1c1f" : Theme.text

		function isPlain(p) { return /\.(txt|md|markdown|log|csv|json|xml|ini|conf|sh|py|js|qml|c|h|cpp|css|toml|yaml|yml)$/i.test(p) }
		function openPath(p) {
			if (p === "") return
			path = p; rich = !isPlain(p)
			edit.textDocument.source = "file://" + p
		}
		function save() {
			if (path === "") { files.save(win.fileName === "Untitled" ? "Untitled" : win.fileName, win.rich ? ["html", "md", "txt"] : ["txt", "md"], p => { win.saveTo(p); if (win.closing) Qt.quit() }); return }
			edit.textDocument.save()
		}
		function saveTo(p) {
			if (!/\.[A-Za-z0-9]+$/.test(p)) p += rich ? ".html" : ".txt"
			path = p
			edit.textDocument.saveAs("file://" + p)
		}
		function makePlain(v) {
			if (v === rich) return
			const t = edit.getText(0, edit.length)
			rich = v
			if (!v) edit.text = t
			if (path !== "") path = ""
		}
		// Saved documents save themselves a moment after each change.
		Timer { id: autosave; interval: 2500; onTriggered: if (win.path !== "" && edit.textDocument.modified) edit.textDocument.save() }
		Component.onCompleted: openPath(Quickshell.env("WACOS_OPEN") || "")

		property bool closing: false
		property string flash: ""
		function say(t) { flash = t; flashOff.restart() }
		Timer { id: flashOff; interval: 3000; onTriggered: win.flash = "" }

		// ---- Formatting the selection ---------------------------------------------------------------
		function sel() { return edit.cursorSelection }
		function toggle(what) {
			const f = sel().font
			if (what === "bold") f.bold = !f.bold
			else if (what === "italic") f.italic = !f.italic
			else if (what === "underline") f.underline = !f.underline
			else f.strikeout = !f.strikeout
			sel().font = f; edit.forceActiveFocus()
		}
		function setSize(px) { const f = sel().font; f.pixelSize = Math.max(8, Math.min(144, px)); sel().font = f; edit.forceActiveFocus() }
		function setFamily(n) { const f = sel().font; f.family = n; sel().font = f; edit.forceActiveFocus() }
		function setInk(c) { sel().color = c; edit.forceActiveFocus() }
		function setAlign(a) { sel().alignment = a; edit.forceActiveFocus() }
		function bullets() {
			// A bullet at the start of each selected line (or the current one); taken off again if all have one.
			const text = edit.getText(0, edit.length)
			let a = text.lastIndexOf("\n", Math.max(0, edit.selectionStart - 1)) + 1
			let b = text.indexOf("\n", edit.selectionEnd); if (b < 0) b = text.length
			const starts = [a]; for (let i = a; i < b; i++) if (text[i] === "\n") starts.push(i + 1)
			const all = starts.every(s => text.substr(s, 2) === "• ")
			for (let i = starts.length - 1; i >= 0; i--) { if (all) edit.remove(starts[i], starts[i] + 2); else if (text.substr(starts[i], 2) !== "• ") edit.insert(starts[i], "• ") }
			edit.forceActiveFocus()
		}

		// ---- Find and replace ------------------------------------------------------------------------
		property int hits: 0
		function find(dir) {
			const q = findField.text; if (q === "") { hits = 0; return }
			const text = edit.getText(0, edit.length).toLowerCase(), needle = q.toLowerCase()
			hits = text.split(needle).length - 1
			if (hits === 0) return
			let at = dir >= 0 ? text.indexOf(needle, dir === 0 ? edit.selectionStart : edit.selectionEnd) : text.lastIndexOf(needle, Math.max(0, edit.selectionStart - 1))
			if (at < 0) at = dir >= 0 ? text.indexOf(needle) : text.lastIndexOf(needle)
			edit.select(at, at + q.length)
			const r = edit.positionToRectangle(at)
			if (r.y < scroller.contentY || r.y > scroller.contentY + scroller.height - 40) scroller.contentY = Math.max(0, Math.min(Math.max(0, scroller.contentHeight - scroller.height), r.y - scroller.height / 3))
		}
		function replaceOne() {
			if (edit.selectedText.toLowerCase() === findField.text.toLowerCase() && findField.text !== "") { const a = edit.selectionStart; edit.remove(a, edit.selectionEnd); edit.insert(a, replaceField.text); edit.cursorPosition = a + replaceField.text.length }
			find(1)
		}
		function replaceAll() {
			const q = findField.text.toLowerCase(); if (q === "") return
			let text = edit.getText(0, edit.length).toLowerCase(), at = text.lastIndexOf(q)
			while (at >= 0) { edit.remove(at, at + q.length); edit.insert(at, replaceField.text); at = at > 0 ? text.lastIndexOf(q, at - 1) : -1 }
			hits = 0
		}
		readonly property int words: { edit.length; const t = edit.getText(0, edit.length).trim(); return t === "" ? 0 : t.split(/\s+/).length }

		component Tool: Rectangle {
			id: tool
			property string icon: ""
			property string label: ""
			property bool on: false
			property bool enabled: true
			signal clicked()
			width: label !== "" ? lab.implicitWidth + 20 : 30; height: 28; radius: 14
			color: on ? Theme.fillStrong : tm.containsMouse && enabled ? Theme.fill : "transparent"
			opacity: enabled ? 1 : 0.35
			Behavior on color { ColorAnimation { duration: Theme.fast } }
			Ico { visible: tool.icon !== ""; anchors.centerIn: parent; name: tool.icon; size: 15; color: Theme.text }
			Text { id: lab; visible: tool.label !== ""; anchors.centerIn: parent; text: tool.label; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
			MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: if (tool.enabled) tool.clicked() }
		}
		component Group: Rectangle {
			default property alias inner: groupRow.data
			height: 32; width: groupRow.implicitWidth + 4; radius: 16; color: Theme.fill
			Row { id: groupRow; x: 2; y: 2 }
		}

		Item {
			id: root
			anchors.fill: parent

			Shortcut { sequence: "Ctrl+S"; onActivated: win.save() }
			Shortcut { sequence: "Ctrl+Shift+S"; onActivated: files.save(win.fileName === "Untitled" ? "Untitled" : win.fileName, win.rich ? ["html", "md", "txt"] : ["txt", "md"], p => { win.saveTo(p); if (win.closing) Qt.quit() }) }
			Shortcut { sequence: "Ctrl+O"; onActivated: files.open(["html", "htm", "txt", "md", "log", "json", "csv"], p => win.openPath(p)) }
			Shortcut { sequence: "Ctrl+N"; onActivated: Quickshell.execDetached(["qs", "-p", Quickshell.shellDir + "/app-textedit.qml"]) }
			Shortcut { sequence: "Ctrl+F"; onActivated: { win.findShown = true; findField.input.forceActiveFocus(); findField.input.selectAll() } }
			Shortcut { sequence: "Ctrl+G"; onActivated: win.find(1) }
			Shortcut { sequence: "Ctrl+Shift+G"; onActivated: win.find(-1) }
			Shortcut { sequence: "Ctrl+B"; enabled: win.rich; onActivated: win.toggle("bold") }
			Shortcut { sequence: "Ctrl+I"; enabled: win.rich; onActivated: win.toggle("italic") }
			Shortcut { sequence: "Ctrl+U"; enabled: win.rich; onActivated: win.toggle("underline") }
			Shortcut { sequence: "Ctrl+P"; onActivated: printer.run("", true) }
			Shortcut { sequence: "Ctrl+Shift+T"; onActivated: win.makePlain(!win.rich) }
			Shortcut { sequence: "Ctrl+="; onActivated: win.zoom = Math.min(3, win.zoom + 0.1) }
			Shortcut { sequence: "Ctrl+-"; onActivated: win.zoom = Math.max(0.5, win.zoom - 0.1) }
			Shortcut { sequence: "Ctrl+0"; onActivated: win.zoom = 1 }
			Shortcut { sequence: "Escape"; enabled: win.findShown; onActivated: { win.findShown = false; edit.forceActiveFocus() } }

			// Title and document menu
			Text {
				anchors.horizontalCenter: parent.horizontalCenter; y: 13
				text: win.title; color: Theme.text; opacity: 0.86
				font { family: Theme.font; pixelSize: 13; weight: Font.Bold }
			}
			Row {
				anchors { right: parent.right; rightMargin: 12 } y: 7; spacing: 4
				Tool { icon: "search"; on: win.findShown; onClicked: { win.findShown = !win.findShown; if (win.findShown) findField.input.forceActiveFocus() } }
				Tool {
					icon: "dots"
					onClicked: menu.popup(root.width - 240, 40, [
						["New", () => Quickshell.execDetached(["qs", "-p", Quickshell.shellDir + "/app-textedit.qml"])], ["Open…", () => files.open(["html", "htm", "txt", "md", "log", "json", "csv"], p => win.openPath(p))], null,
						["Save", () => win.save()], ["Save As…", () => files.save(win.fileName === "Untitled" ? "Untitled" : win.fileName, win.rich ? ["html", "md", "txt"] : ["txt", "md"], p => { win.saveTo(p); if (win.closing) Qt.quit() })], ["Export as PDF…", () => files.save(win.fileName.replace(/\.[^.]+$/, ""), ["pdf"], p => printer.run(p, false))], ["Print…", () => printer.run("", true)], null,
						[win.rich ? "Make Plain Text" : "Make Rich Text", () => win.makePlain(!win.rich)],
						["Wrap to Page", () => { Prefs.setOpt("textedit-page", !win.wrapPage) }, win.wrapPage], null,
						["Zoom In", () => win.zoom = Math.min(3, win.zoom + 0.1)], ["Zoom Out", () => win.zoom = Math.max(0.5, win.zoom - 0.1)], ["Actual Size", () => win.zoom = 1]])
				}
			}

			// Format bar (rich text only)
			Item {
				id: bar
				y: 44; width: parent.width; height: win.rich ? 40 : 0; clip: true
				Behavior on height { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
				Row {
					anchors.horizontalCenter: parent.horizontalCenter; y: 2; spacing: 8
					Group {
						Tool { label: edit.cursorSelection.font.family; width: 118; onClicked: { const at = mapToItem(root, 0, height + 4); menu.popup(at.x, at.y, win.families.map(n => [n, () => win.setFamily(n), edit.cursorSelection.font.family === n])) } }
					}
					Group {
						Tool { icon: "minus"; onClicked: win.setSize(edit.cursorSelection.font.pixelSize - 1) }
						Tool { label: String(edit.cursorSelection.font.pixelSize); width: 34; onClicked: { const at = mapToItem(root, 0, height + 4); menu.popup(at.x, at.y, [10, 12, 14, 16, 18, 24, 32, 48, 64].map(n => [String(n), () => win.setSize(n), edit.cursorSelection.font.pixelSize === n])) } }
						Tool { icon: "plus"; onClicked: win.setSize(edit.cursorSelection.font.pixelSize + 1) }
					}
					Group {
						Tool { icon: "bold"; on: edit.cursorSelection.font.bold; onClicked: win.toggle("bold") }
						Tool { icon: "italic"; on: edit.cursorSelection.font.italic; onClicked: win.toggle("italic") }
						Tool { icon: "underline"; on: edit.cursorSelection.font.underline; onClicked: win.toggle("underline") }
						Tool { icon: "strike"; on: edit.cursorSelection.font.strikeout; onClicked: win.toggle("strike") }
					}
					Group {
						Item {
							width: 30; height: 28
							Rectangle { anchors.centerIn: parent; width: 16; height: 16; radius: 8; color: edit.cursorSelection.color; border { width: 1; color: Theme.line } }
							MouseArea { anchors.fill: parent; onClicked: swatches.shown = !swatches.shown }
						}
					}
					Group {
						Tool { icon: "alignleft"; on: edit.cursorSelection.alignment === Qt.AlignLeft; onClicked: win.setAlign(Qt.AlignLeft) }
						Tool { icon: "aligncenter"; on: edit.cursorSelection.alignment === Qt.AlignHCenter; onClicked: win.setAlign(Qt.AlignHCenter) }
						Tool { icon: "alignright"; on: edit.cursorSelection.alignment === Qt.AlignRight; onClicked: win.setAlign(Qt.AlignRight) }
					}
					Group { Tool { icon: "bullets"; onClicked: win.bullets() } }
					Group {
						Tool { icon: "undo"; enabled: edit.canUndo; onClicked: edit.undo() }
						Tool { icon: "redo"; enabled: edit.canRedo; onClicked: edit.redo() }
					}
				}
			}

			// Find bar
			Item {
				id: findBar
				y: 44 + bar.height; width: parent.width; height: win.findShown ? 42 : 0; clip: true
				Behavior on height { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
				Row {
					anchors { right: parent.right; rightMargin: 14 } y: 4; spacing: 6
					Text { anchors.verticalCenter: parent.verticalCenter; text: findField.text === "" ? "" : win.hits === 0 ? "Not found" : win.hits + " found"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
					UiField { id: findField; width: 190; icon: "search"; hint: "Find"; onEdited: win.find(0); onAccepted: win.find(1) }
					UiField { id: replaceField; width: 170; hint: "Replace with"; onAccepted: win.replaceOne() }
					UiButton { round: true; icon: "back"; onClicked: win.find(-1) }
					UiButton { round: true; icon: "fwd"; onClicked: win.find(1) }
					UiButton { text: "Replace"; onClicked: win.replaceOne() }
					UiButton { text: "All"; onClicked: win.replaceAll() }
					UiButton { text: "Done"; onClicked: { win.findShown = false; edit.forceActiveFocus() } }
				}
			}

			Rectangle { y: 44 + bar.height + findBar.height; width: parent.width; height: 1; color: win.sep }

			// The page
			Flickable {
				id: scroller
				anchors { fill: parent; topMargin: 45 + bar.height + findBar.height; bottomMargin: 24 }
				clip: true
				contentWidth: width; contentHeight: sheet.height + (win.wrapPage ? 40 : 0)
				boundsBehavior: Flickable.StopAtBounds
				// Dragging selects text, so the page scrolls with the wheel only.
				interactive: false
				WheelHandler { onWheel: e => scroller.contentY = Math.max(0, Math.min(Math.max(0, scroller.contentHeight - scroller.height), scroller.contentY - e.angleDelta.y)) }
				Rectangle {
					id: sheet
					readonly property real pageWidth: 794 * win.zoom
					x: win.wrapPage ? Math.max(0, (scroller.width - width) / 2) : 0; y: win.wrapPage ? 20 : 0
					width: win.wrapPage ? Math.min(pageWidth, scroller.width) : scroller.width
					height: Math.max(edit.implicitHeight + 2 * edit.y, win.wrapPage ? width * 1.414 : scroller.height)
					color: win.paper; radius: win.wrapPage ? 4 : 0
					TextEdit {
						id: edit
						x: (win.wrapPage ? 72 : 22) * Math.min(1, win.zoom); y: (win.wrapPage ? 64 : 14) * Math.min(1, win.zoom)
						width: parent.width - 2 * x
						focus: true
						textFormat: win.rich ? TextEdit.RichText : TextEdit.PlainText
						wrapMode: TextEdit.Wrap
						color: win.ink
						selectionColor: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45); selectedTextColor: win.ink
						selectByMouse: true; persistentSelection: true; tabStopDistance: 36 * win.zoom
						font { family: win.rich ? Theme.font : "JetBrains Mono"; pixelSize: Math.round((win.rich ? 14 : 13) * win.zoom) }
						cursorDelegate: Rectangle { width: 1.5; color: Theme.accent; visible: edit.cursorVisible }
						textDocument.onModifiedChanged: if (textDocument.modified) autosave.restart()
						onTextChanged: if (win.path !== "") autosave.restart()
						onCursorRectangleChanged: {
							const top = sheet.y + y + cursorRectangle.y, bottom = top + cursorRectangle.height
							if (top < scroller.contentY) scroller.contentY = Math.max(0, top - 10)
							else if (bottom > scroller.contentY + scroller.height) scroller.contentY = bottom - scroller.height + 10
						}
						MouseArea {
							anchors.fill: parent; acceptedButtons: Qt.RightButton; cursorShape: Qt.IBeamCursor
							onClicked: e => { const at = mapToItem(root, e.x, e.y); menu.popup(at.x, at.y, [["Cut", edit.selectedText !== "" ? () => edit.cut() : null], ["Copy", edit.selectedText !== "" ? () => edit.copy() : null], ["Paste", edit.canPaste ? () => edit.paste() : null], null, ["Select All", () => edit.selectAll()]]) }
						}
					}
				}
				MouseArea { anchors.fill: parent; z: -1; onClicked: { edit.forceActiveFocus(); edit.cursorPosition = edit.length } }
			}
			// Scroll bar
			Rectangle {
				visible: scroller.contentHeight > scroller.height
				anchors.right: parent.right; anchors.rightMargin: 3
				y: scroller.y + scroller.visibleArea.yPosition * scroller.height; width: 6; height: Math.max(24, scroller.visibleArea.heightRatio * scroller.height); radius: 3
				color: Theme.text; opacity: scroller.moving ? 0.45 : 0.18
				Behavior on opacity { NumberAnimation { duration: Theme.normal } }
			}

			// Status line
			Text {
				anchors { left: parent.left; leftMargin: 14; bottom: parent.bottom; bottomMargin: 5 }
				text: win.words + (win.words === 1 ? " word" : " words") + "  ·  " + edit.length + " characters" + (win.zoom !== 1 ? "  ·  " + Math.round(win.zoom * 100) + "%" : "")
				color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 }
			}
			Text {
				id: note
				anchors { right: parent.right; rightMargin: 14; bottom: parent.bottom; bottomMargin: 5 }
				color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 }
				text: win.flash !== "" ? win.flash : win.path === "" ? (win.rich ? "Rich text" : "Plain text") : edit.textDocument.modified ? "Edited" : "Saved"
			}

			// Colour swatches under the format bar
			Rectangle {
				id: swatches
				property bool shown: false
				visible: opacity > 0.01; opacity: shown && win.rich ? 1 : 0; scale: shown ? 1 : 0.96
				Behavior on opacity { NumberAnimation { duration: Theme.fast } }
				Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
				anchors.horizontalCenter: parent.horizontalCenter; y: 86; z: 50
				width: swRow.implicitWidth + 20; height: 40; radius: 20
				color: Theme.dark ? Qt.rgba(0.16, 0.165, 0.19, 0.97) : Qt.rgba(0.97, 0.975, 0.98, 0.97); border { width: 1; color: Theme.line }
				Row {
					id: swRow
					anchors.centerIn: parent; spacing: 8
					Repeater {
						model: win.inks
						Rectangle {
							required property string modelData
							width: 22; height: 22; radius: 11; color: modelData; border { width: 1; color: Theme.line }
							scale: sm.pressed ? 0.9 : 1
							MouseArea { id: sm; anchors.fill: parent; onClicked: { win.setInk(parent.modelData); swatches.shown = false } }
						}
					}
				}
			}

			// Printing and PDF: the text is laid out on A4 pages and each page is saved as a picture.
			Item {
				id: printer
				visible: false
				x: -6000      // laid out beside the window, never over it
				width: 794; height: 1123
				property string target: ""
				property bool toPrinter: false
				property var shots: []
				property int page: 0
				readonly property int inner: 1123 - 2 * 72
				readonly property int pages: Math.max(1, Math.ceil(copy.implicitHeight / inner))
				function run(out, print) {
					toPrinter = print; target = out !== "" ? (/\.pdf$/i.test(out) ? out : out + ".pdf") : "/tmp/wacos-textedit-print.pdf"
					shots = []; page = 0; visible = true
					Qt.callLater(next)
				}
				function next() {
					if (page >= pages) { visible = false; join.command = ["wacos-pdf", "join", target].concat(shots); join.running = true; return }
					const f = "/tmp/wacos-textedit-page-" + page + ".png"
					frame.grabToImage(r => { r.saveToFile(f); printer.shots = printer.shots.concat([f]); printer.page++; printer.next() })
				}
				Process {
					id: join
					onExited: code => {
						Quickshell.execDetached(["rm", "-f"].concat(printer.shots))
						if (code !== 0) { win.say("Could not write the PDF"); return }
						if (printer.toPrinter) Quickshell.execDetached(["lp", printer.target]); else win.say("PDF saved")
					}
				}
				Rectangle {
					id: frame
					anchors.fill: parent; color: "#ffffff"; clip: true
					Item {
						x: 72; y: 72; width: 794 - 144; height: printer.inner; clip: true
						TextEdit {
							id: copy
							y: -printer.page * printer.inner; width: parent.width
							readOnly: true; textFormat: edit.textFormat; wrapMode: TextEdit.Wrap; color: "#1c1c1f"
							text: printer.visible ? (win.rich ? edit.text.replace(/color:#f5f5f7/g, "color:#1c1c1f") : edit.text) : ""
							font { family: edit.font.family; pixelSize: win.rich ? 14 : 13 }
						}
					}
				}
			}

			UiSheet {
				id: closeSheet
				cardWidth: 400; cardHeight: 170
				Text { x: 22; y: 20; width: parent.width - 44; wrapMode: Text.WordWrap; text: "Do you want to keep the changes to “" + win.fileName + "”?"; color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.Bold } }
				Text { x: 22; y: 66; width: parent.width - 44; wrapMode: Text.WordWrap; text: "Your changes will be lost if you don't save them."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
				UiButton { anchors { left: parent.left; bottom: parent.bottom; margins: 16 } text: "Don't Save"; kind: "tint"; tint: "#ff453a"; onClicked: Qt.quit() }
				Row {
					anchors { right: parent.right; bottom: parent.bottom; margins: 16 } spacing: 8
					UiButton { text: "Cancel"; onClicked: closeSheet.close() }
					UiButton { text: "Save"; kind: "accent"; onClicked: { closeSheet.close(); if (win.path === "") { win.closing = true; files.save(win.fileName === "Untitled" ? "Untitled" : win.fileName, win.rich ? ["html", "md", "txt"] : ["txt", "md"], p => { win.saveTo(p); if (win.closing) Qt.quit() }) } else { edit.textDocument.save(); Qt.quit() } } }
				}
			}
			UiFilePanel { id: files }
			UiMenu { id: menu }
		}
	}
}
