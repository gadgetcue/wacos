import "lib/Paths.js" as Paths
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// The area picker over a frozen, dimmed copy of the screen, and the capture toolbar.
// Area: drag to select; letting go captures, or keeps the box to adjust first (drag inside to move,
// drag a handle to resize, arrows nudge, Shift resizes, Ctrl moves ten; Return or a double click
// captures). Chips give sizes and ratios. Esc or a right click cancels.
PanelWindow {
	id: pick
	property string mode: "area"      // area: just the picker; toolbar and record: with the toolbar
	readonly property bool bar: mode !== "area"
	property string kind: "area"      // what the toolbar has picked: screen, window, area
	property bool record: mode === "record"
	property bool optionsOpen: false
	property int count: 0             // the countdown, while it runs
	property bool gone: false
	readonly property string frozen: Quickshell.env("WACOS_CAPTURE_FROZEN") || ""

	screen: Quickshell.screens.find(s => s.name === Quickshell.env("WACOS_CAPTURE_SCREEN")) || Quickshell.screens[0]
	anchors { top: true; bottom: true; left: true; right: true }
	exclusionMode: ExclusionMode.Ignore
	color: "transparent"
	visible: !gone
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "wacos-capture"
	WlrLayershell.keyboardFocus: count > 0 ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
	// While counting down, clicks go through to the desktop, except on the number (which cancels).
	mask: Region { item: count > 0 ? number : everything }

	// ---------- the selection, in window pixels ----------
	property rect sel: Qt.rect(0, 0, 0, 0)
	readonly property bool has: sel.width > 2 && sel.height > 2
	property real ratio: 0            // width / height kept while dragging, 0 = free
	property string preset: ""
	readonly property bool adjust: bar || Prefs.opt("capture-adjust", false) === true
	readonly property real k: still.sourceSize.width > 0 && width > 0 ? still.sourceSize.width / width : 1   // picture pixels per window pixel

	function fit(x, y, w, h) {
		w = Math.min(w, width); h = Math.min(h, height)
		return Qt.rect(Math.round(Math.max(0, Math.min(x, width - w))), Math.round(Math.max(0, Math.min(y, height - h))), Math.round(w), Math.round(h))
	}
	function centred(w, h) {
		const cx = has ? sel.x + sel.width / 2 : width / 2, cy = has ? sel.y + sel.height / 2 : height / 2
		return fit(cx - w / 2, cy - h / 2, w, h)
	}
	function size(name, w, h) { kind = "area"; preset = name; ratio = 0; sel = centred(w / k, h / k) }
	function shape(name, r) {
		kind = "area"; preset = name; ratio = r
		let w = has ? sel.width : width / 2, h = w / r
		if (h > height * 0.8) { h = height * 0.8; w = h * r }
		sel = centred(w, h)
	}
	function last() {
		const l = Prefs.opt("capture-last", null)
		if (l && l.length === 4) { kind = "area"; preset = "last"; ratio = 0; sel = fit(l[0], l[1], l[2], l[3]) }
	}
	readonly property var saved: Prefs.opt("capture-presets", [])

	// ---------- doing it ----------
	function cancel() { Qt.quit() }
	function pixels() { return [Math.round(sel.x * k), Math.round(sel.y * k), Math.round(sel.width * k), Math.round(sel.height * k)].map(String) }
	function go() {
		if (kind === "area") { if (!has) return; Prefs.setOpt("capture-last", [sel.x, sel.y, sel.width, sel.height]) }
		const wait = bar ? Number(Prefs.opt("capture-timer", 0)) : 0
		optionsOpen = false
		if (wait > 0) { count = wait; tick.start(); return }
		finish(false)
	}
	function finish(later) {
		let cmd
		if (kind === "window" && !record) cmd = ["wacos-capture", "window"]   // the person clicks the window next
		else if (record) {
			cmd = ["wacos-capture", "start"]
			if (kind === "window") cmd.push("--window")
			if (kind === "area") cmd = cmd.concat(["--crop"], pixels(), [String(still.sourceSize.width), String(still.sourceSize.height)])
		} else if (!later) {
			cmd = ["wacos-capture", "finish", frozen].concat(kind === "area" ? pixels() : [])
		} else if (kind === "area") {
			cmd = ["sh", "-c", "wacos-capture grab \"$0\" && wacos-capture finish \"$0\" \"$@\"", frozen].concat(pixels())
		} else cmd = ["wacos-capture", "full"]
		gone = true
		Quickshell.execDetached(cmd)
		leave.start()
	}
	Timer { id: leave; interval: 150; onTriggered: Qt.quit() }
	Timer { id: tick; interval: 1000; repeat: true; onTriggered: if (--pick.count <= 0) { stop(); pick.gone = true; settle.start() } }
	Timer { id: settle; interval: 250; onTriggered: pick.finish(true) }

	Item { id: everything; anchors.fill: parent }
	Item {
		id: layer_
		anchors.fill: parent
		visible: pick.count === 0
		focus: true
		Keys.onEscapePressed: pick.optionsOpen ? pick.optionsOpen = false : pick.cancel()
		Keys.onReturnPressed: pick.go()
		Keys.onEnterPressed: pick.go()
		Keys.onPressed: e => {
			const d = { [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] }[e.key]
			if (!d || !pick.has) return
			const n = e.modifiers & Qt.ControlModifier ? 10 : 1, r = pick.sel
			if (e.modifiers & Qt.ShiftModifier) { pick.ratio = 0; pick.sel = pick.fit(r.x, r.y, Math.max(8, r.width + d[0] * n), Math.max(8, r.height + d[1] * n)) }
			else pick.sel = pick.fit(r.x + d[0] * n, r.y + d[1] * n, r.width, r.height)
			e.accepted = true
		}

		Image { id: still; anchors.fill: parent; source: pick.frozen ? Paths.url(pick.frozen) : ""; cache: false }

		// Everything outside the selection is dimmed.
		Repeater {
			model: pick.kind === "area" && pick.has ? [
				Qt.rect(0, 0, pick.width, pick.sel.y), Qt.rect(0, pick.sel.y + pick.sel.height, pick.width, pick.height - pick.sel.y - pick.sel.height),
				Qt.rect(0, pick.sel.y, pick.sel.x, pick.sel.height), Qt.rect(pick.sel.x + pick.sel.width, pick.sel.y, pick.width - pick.sel.x - pick.sel.width, pick.sel.height)
			] : [Qt.rect(0, 0, pick.width, pick.height)]
			Rectangle { required property rect modelData; x: modelData.x; y: modelData.y; width: modelData.width; height: modelData.height; color: Qt.rgba(0, 0, 0, pick.kind === "area" ? 0.38 : 0.18) }
		}

		MouseArea {
			id: drag
			anchors.fill: parent
			hoverEnabled: true
			acceptedButtons: Qt.LeftButton | Qt.RightButton
			property string part: ""     // "", "move", or the edges being dragged: l r t b
			property point from
			property rect start
			function at(x, y) {
				if (!pick.has || !pick.adjust) return ""
				const r = pick.sel, m = 10
				if (x < r.x - m || x > r.x + r.width + m || y < r.y - m || y > r.y + r.height + m) return ""
				const edges = (Math.abs(x - r.x) <= m ? "l" : Math.abs(x - r.x - r.width) <= m ? "r" : "") + (Math.abs(y - r.y) <= m ? "t" : Math.abs(y - r.y - r.height) <= m ? "b" : "")
				return edges || "move"
			}
			cursorShape: {
				const p = pressed ? part : at(mouseX, mouseY)
				return pick.kind !== "area" ? Qt.PointingHandCursor : p === "move" ? Qt.SizeAllCursor : p === "lt" || p === "rb" ? Qt.SizeFDiagCursor : p === "rt" || p === "lb" ? Qt.SizeBDiagCursor
					: p === "l" || p === "r" ? Qt.SizeHorCursor : p === "t" || p === "b" ? Qt.SizeVerCursor : Qt.CrossCursor
			}
			onPressed: e => {
				if (e.button === Qt.RightButton) { pick.cancel(); return }
				if (pick.optionsOpen) { pick.optionsOpen = false; return }
				if (pick.kind !== "area") { pick.go(); return }
				from = Qt.point(e.x, e.y); start = pick.sel; part = at(e.x, e.y)
				if (part === "") { part = "new"; pick.sel = Qt.rect(e.x, e.y, 0, 0) }
			}
			onPositionChanged: e => {
				if (!(pressedButtons & Qt.LeftButton) || part === "") return
				const x = Math.max(0, Math.min(e.x, width)), y = Math.max(0, Math.min(e.y, height))
				if (part === "move") { pick.sel = pick.fit(start.x + x - from.x, start.y + y - from.y, start.width, start.height); return }
				let l = start.x, t = start.y, r = start.x + start.width, b = start.y + start.height
				if (part === "new") { l = from.x; t = from.y; r = x; b = y }
				else {
					if (part.indexOf("l") >= 0) l = x
					if (part.indexOf("r") >= 0) r = x
					if (part.indexOf("t") >= 0) t = y
					if (part.indexOf("b") >= 0) b = y
				}
				let w = Math.abs(r - l), h = Math.abs(b - t)
				if (pick.ratio > 0) h = w / pick.ratio
				pick.sel = pick.fit(part === "new" && x < from.x ? from.x - w : Math.min(l, r), part === "new" && y < from.y ? from.y - h : Math.min(t, b), w, h)
			}
			onReleased: e => {
				const was = part; part = ""
				if (e.button === Qt.LeftButton && was === "new" && !pick.adjust) pick.has ? pick.go() : (pick.sel = Qt.rect(0, 0, 0, 0))
			}
			onDoubleClicked: e => { if (e.button === Qt.LeftButton && pick.kind === "area" && at(e.x, e.y) !== "") pick.go() }
		}

		// The box, its handles and its size.
		Item {
			visible: pick.kind === "area" && pick.has
			x: pick.sel.x; y: pick.sel.y; width: pick.sel.width; height: pick.sel.height
			Rectangle { anchors { fill: parent; margins: -1 } color: "transparent"; border { width: 1; color: "#ffffff" } }
			Repeater {
				model: pick.adjust ? [[0, 0], [0.5, 0], [1, 0], [0, 0.5], [1, 0.5], [0, 1], [0.5, 1], [1, 1]] : []
				Rectangle { required property var modelData; x: modelData[0] * parent.width - 4; y: modelData[1] * parent.height - 4; width: 8; height: 8; radius: 4; color: "#ffffff"; border { width: 1; color: "#80000000" } }
			}
			Rectangle {
				anchors.horizontalCenter: parent.horizontalCenter
				y: parent.y + parent.height + 32 < pick.height ? parent.height + 8 : parent.height - 30
				width: dim.implicitWidth + 16; height: 22; radius: 11; color: Qt.rgba(0, 0, 0, 0.66)
				Text { id: dim; anchors.centerIn: parent; text: Math.round(pick.sel.width * pick.k) + " × " + Math.round(pick.sel.height * pick.k); color: "#ffffff"; font { family: Theme.font; weight: Font.Medium; pixelSize: 12; features: ({ tnum: 1 }) } }
			}
		}

		Text {
			visible: !pick.has && pick.kind === "area" && drag.part === ""
			anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.4
			text: pick.adjust ? "Drag to select, then Return  ·  Esc cancels" : "Drag to select, release to capture  ·  Esc cancels"
			color: "#ffffff"; style: Text.Outline; styleColor: "#80000000"; font { family: Theme.font; weight: Font.Medium; pixelSize: 15 }
		}

		// ---------- size and ratio chips ----------
		component Chip: Rectangle {
			id: chip
			property string text
			property bool lit: false
			signal picked(int button)
			width: label.implicitWidth + 22; height: 26; radius: 13
			color: lit ? Theme.accent : Qt.rgba(0.1, 0.1, 0.12, cm.containsMouse ? 0.92 : 0.76)
			border { width: 1; color: Qt.rgba(1, 1, 1, 0.18) }
			Text { id: label; anchors.centerIn: parent; text: chip.text; color: "#ffffff"; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
			MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: e => chip.picked(e.button) }
		}
		Flow {
			visible: pick.kind === "area" && drag.part === "" && !pick.optionsOpen
			width: Math.min(implicit, pick.width - 80)
			readonly property real implicit: { let w = -spacing; for (let i = 0; i < children.length; i++) if (children[i].visible && children[i].width > 0) w += children[i].width + spacing; return Math.max(100, w) }
			x: (pick.width - width) / 2
			y: pick.height - (pick.bar ? 160 : 100)
			spacing: 7
			Chip { visible: !pick.bar; text: "Window"; onPicked: { pick.kind = "window"; pick.go() } }
			Chip { text: "Free"; lit: pick.preset === ""; onPicked: { pick.preset = ""; pick.ratio = 0; pick.sel = Qt.rect(0, 0, 0, 0) } }
			Chip { text: "1280 × 720"; lit: pick.preset === "1280x720"; onPicked: pick.size("1280x720", 1280, 720) }
			Chip { text: "1920 × 1080"; lit: pick.preset === "1920x1080"; onPicked: pick.size("1920x1080", 1920, 1080) }
			Chip { text: "16:9"; lit: pick.preset === "16:9"; onPicked: pick.shape("16:9", 16 / 9) }
			Chip { text: "4:3"; lit: pick.preset === "4:3"; onPicked: pick.shape("4:3", 4 / 3) }
			Chip { text: "1:1"; lit: pick.preset === "1:1"; onPicked: pick.shape("1:1", 1) }
			Repeater {
				model: pick.saved
				Chip {
					required property string modelData
					readonly property var wh: modelData.split("x").map(Number)
					text: wh[0] + " × " + wh[1]; lit: pick.preset === modelData
					// A right click removes a saved size.
					onPicked: b => b === Qt.RightButton ? Prefs.setOpt("capture-presets", pick.saved.filter(s => s !== modelData)) : pick.size(modelData, wh[0], wh[1])
				}
			}
			Chip {
				visible: pick.has && pick.preset === ""
				text: "+ Save size"
				onPicked: { const s = Math.round(pick.sel.width * pick.k) + "x" + Math.round(pick.sel.height * pick.k); Prefs.setOpt("capture-presets", pick.saved.filter(v => v !== s).concat(s).slice(-8)); pick.preset = s }
			}
			Chip { visible: !!Prefs.opt("capture-last", null); text: "Last region"; lit: pick.preset === "last"; onPicked: pick.last() }
			Chip { visible: !pick.bar; text: pick.adjust ? "Adjust first: On" : "Adjust first: Off"; lit: pick.adjust; onPicked: Prefs.setOpt("capture-adjust", !pick.adjust) }
		}

		// ---------- the toolbar ----------
		component Tool: Rectangle {
			id: tool
			property string name
			property bool lit: false
			signal picked()
			width: 40; height: 34; radius: 10
			color: lit ? Qt.rgba(1, 1, 1, 0.24) : tm.containsMouse ? Qt.rgba(1, 1, 1, 0.1) : "transparent"
			CaptureGlyph { anchors.centerIn: parent; name: tool.name; size: 22 }
			MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: tool.picked() }
		}
		component Divider: Item { width: 9; height: 34; Rectangle { anchors.centerIn: parent; width: 1; height: 22; color: Qt.rgba(1, 1, 1, 0.22) } }
		function choose(what, rec) {
			pick.optionsOpen = false
			pick.kind = what; pick.record = rec
			if (what === "area" && !pick.has) { if (Prefs.opt("capture-remember", true) !== false && Prefs.opt("capture-last", null)) pick.last(); else pick.shape("", 1.6); pick.ratio = 0; pick.preset = "" }
		}
		Component.onCompleted: forceActiveFocus()
		Rectangle {
			id: tools
			visible: pick.bar
			anchors.horizontalCenter: parent.horizontalCenter
			y: pick.height - 100
			width: row.implicitWidth + 16; height: 48; radius: 24
			color: Qt.rgba(0.13, 0.13, 0.15, 0.93); border { width: 1; color: Qt.rgba(1, 1, 1, 0.2) }
			MouseArea { anchors.fill: parent }
			Row {
				id: row
				anchors.centerIn: parent
				spacing: 2
				Tool { name: "close"; onPicked: pick.cancel() }
				Divider {}
				Repeater {
					model: ["screen", "window", "area"]
					Tool { required property string modelData; name: modelData; lit: !pick.record && pick.kind === modelData; onPicked: layer_.choose(modelData, false) }
				}
				Divider {}
				Repeater {
					model: ["screen", "window", "area"]
					Tool { required property string modelData; name: "rec" + modelData; lit: pick.record && pick.kind === modelData; onPicked: layer_.choose(modelData, true) }
				}
				Divider {}
				Rectangle {
					id: options
					width: optText.implicitWidth + 40; height: 34; radius: 10
					color: pick.optionsOpen || om.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : "transparent"
					Text { id: optText; x: 10; anchors.verticalCenter: parent.verticalCenter; text: "Options"; color: "#ffffff"; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
					CaptureGlyph { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } name: "caret"; size: 14 }
					MouseArea { id: om; anchors.fill: parent; hoverEnabled: true; onClicked: pick.optionsOpen = !pick.optionsOpen }
				}
				Rectangle {
					width: goText.implicitWidth + 30; height: 30; radius: 15; y: 2
					color: gm.pressed ? Qt.rgba(1, 1, 1, 0.3) : Qt.rgba(1, 1, 1, 0.18)
					Text { id: goText; anchors.centerIn: parent; text: pick.record ? "Record" : "Capture"; color: "#ffffff"; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
					MouseArea { id: gm; anchors.fill: parent; onClicked: pick.go() }
				}
			}
		}

		// ---------- Options ----------
		component Opt: Rectangle {
			id: opt
			property string text
			property bool on: false
			signal picked()
			width: 230; height: 24; radius: 6
			color: hm.containsMouse ? Theme.accent : "transparent"
			CaptureGlyph { visible: opt.on; x: 5; anchors.verticalCenter: parent.verticalCenter; name: "check"; size: 13 }
			Text { x: 24; anchors.verticalCenter: parent.verticalCenter; text: opt.text; color: "#ffffff"; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
			MouseArea { id: hm; anchors.fill: parent; hoverEnabled: true; onClicked: opt.picked() }
		}
		component Label: Text { x: 8; topPadding: 6; bottomPadding: 2; color: "#a0a2ac"; font { family: Theme.font; pixelSize: 11; weight: Font.Bold } }
		component Switch_: Opt {
			property string key
			property bool fallback: false
			on: Prefs.opt(key, fallback) === true
			onPicked: Prefs.setOpt(key, !on)
		}
		Rectangle {
			visible: pick.optionsOpen
			x: Math.min(pick.width - width - 8, tools.x + tools.width - width)
			y: tools.y - height - 8
			width: list.implicitWidth + 12; height: list.implicitHeight + 12; radius: 12
			color: Qt.rgba(0.13, 0.13, 0.15, 0.97); border { width: 1; color: Qt.rgba(1, 1, 1, 0.2) }
			MouseArea { anchors.fill: parent }
			Column {
				id: list
				x: 6; y: 6
				readonly property string key: pick.record ? "rec-folder" : "shot-folder"
				readonly property string folder: Prefs.opt(key, "")
				Label { text: "Save to" }
				Opt { text: pick.record ? "Screen Recordings" : "Pictures"; on: list.folder === ""; onPicked: Prefs.setOpt(list.key, "") }
				Opt { text: "Desktop"; on: list.folder === "~/Desktop"; onPicked: Prefs.setOpt(list.key, "~/Desktop") }
				Opt { visible: list.folder !== "" && list.folder !== "~/Desktop"; text: list.folder.split("/").pop(); on: true }
				Label { text: "Timer" }
				Repeater {
					model: [0, 5, 10]
					Opt { required property int modelData; text: modelData === 0 ? "None" : modelData + " Seconds"; on: Number(Prefs.opt("capture-timer", 0)) === modelData; onPicked: Prefs.setOpt("capture-timer", modelData) }
				}
				Label { visible: pick.record; text: "Sound" }
				Switch_ { visible: pick.record; text: "Record Microphone"; key: "capture-mic" }
				Switch_ { visible: pick.record; text: "Record System Audio"; key: "capture-audio" }
				Label { visible: pick.record; text: "Quality" }
				Repeater {
					model: pick.record ? ["Low", "Medium", "High"] : []
					Opt { required property string modelData; required property int index; text: modelData; on: Number(Prefs.opt("capture-quality", 1)) === index; onPicked: Prefs.setOpt("capture-quality", index) }
				}
				Label { text: "Options" }
				Switch_ { text: "Show Floating Thumbnail"; key: "capture-thumbnail"; fallback: true }
				Switch_ { text: "Remember Last Selection"; key: "capture-remember"; fallback: true }
				Switch_ { text: "Show Mouse Pointer"; key: "capture-pointer"; fallback: pick.record }
				Switch_ { visible: pick.record; text: "Copy Recording to Clipboard"; key: "capture-copy-video" }
			}
		}
	}

	Rectangle {
		id: number
		visible: pick.count > 0
		anchors.centerIn: parent
		width: 120; height: 120; radius: 60; color: Qt.rgba(0, 0, 0, 0.66)
		Text { anchors.centerIn: parent; text: pick.count; color: "#ffffff"; font { family: Theme.font; pixelSize: 56; weight: Font.Light } }
		MouseArea { anchors.fill: parent; onClicked: pick.cancel() }
	}
}
