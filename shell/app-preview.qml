//@ pragma UseQApplication
//@ pragma AppId org.wacos.Preview
import "lib/Paths.js" as Paths
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Effects
import QtQuick.Pdf

// Preview: pictures and PDFs with a thumbnail sidebar, zoom, rotate, flip, crop, colour adjustment, markup
// (pen, highlighter, shapes, text, signature), reordering and combining pages, export, print and undo.
// Nothing is written over: exports are new files, and a PDF is saved with each page as a picture.
ShellRoot {
	AppWindow {
		id: win
		title: path === "" ? "Preview" : path.split("/").pop()
		implicitWidth: 980
		implicitHeight: 700
		minimumSize: Qt.size(620, 420)

		AppStore { id: db; name: "preview" }
		property string path: ""
		// One entry per page: where it comes from and what was done to it.
		//   src, frame (page of a PDF), w, h (natural size), rot (0 90 180 270), flipH, flipV,
		//   crop { x y w h } as parts of the whole picture, bright, contrast, sat, marks [...]
		property var pages: []
		property int current: 0
		readonly property var page: pages.length > 0 ? pages[Math.min(current, pages.length - 1)] : null
		property real zoom: 0            // 0 = fit the window
		property bool sidebarShown: true
		property bool markup: false
		property string tool: "pen"      // pen, hl, line, arrow, rect, oval, text, sig, crop
		property color ink: "#ff453a"
		property int thick: 1            // 0 thin, 1 medium, 2 thick
		property var undoStack: []
		property var redoStack: []
		property string flash: ""
		function say(t) { flash = t; flashOff.restart() }
		Timer { id: flashOff; interval: 3000; onTriggered: win.flash = "" }

		function isPdf(p) { return /\.pdf$/i.test(p) }
		function blank(src, frame, w, h) { return { src: src, frame: frame, w: w, h: h, rot: 0, flipH: false, flipV: false, crop: { x: 0, y: 0, w: 1, h: 1 }, bright: 0, contrast: 0, sat: 0, marks: [] } }
		// Reads a file's size and page count, then adds its pages.
		Process {
			id: probe
			property string file: ""
			property bool replace: true
			onExited: Qt.callLater(win.loadNext)
			stdout: StdioCollector {
				onStreamFinished: {
					let info = null
					try { info = JSON.parse(text) } catch (e) {}
					if (!info) { win.say("Can't open " + probe.file.split("/").pop()); return }
					const sizes = []
					for (let i = 0; i < info.pages; i++) sizes.push({ width: info.width, height: info.height })
					win.addPages(probe.file, probe.replace, sizes)
				}
			}
		}
		// One file is read at a time; several dropped together wait their turn.
		property var waiting: []
		property bool reading: false
		function load(p, replace) { waiting.push([p, replace]); if (!reading) loadNext() }
		function loadNext() {
			reading = waiting.length > 0
			if (!reading) return
			const [p, replace] = waiting.shift()
			probe.file = p; probe.replace = replace
			// PDF pages: count and size through the PDF reader; pictures through the picture library.
			if (isPdf(p)) { reader.source = ""; reader.source = Paths.url(p); return }
			probe.command = ["wacos-pdf", "info", p]
			probe.running = true
		}
		function addPages(file, replace, sizes) {
			const added = sizes.map((z, i) => blank(Paths.url(file), i, z.width, z.height))
			if (replace) { pages = added; current = 0; path = file; undoStack = []; redoStack = []; zoom = 0 }
			else { remember(); pages = pages.concat(added); current = pages.length - added.length }
		}
		PdfDocument {
			id: reader
			onStatusChanged: {
				if (status === PdfDocument.Error) { win.say("Can't open " + probe.file.split("/").pop()); Qt.callLater(win.loadNext) }
				if (status !== PdfDocument.Ready) return
				Qt.callLater(win.loadNext)
				const sizes = []
				for (let i = 0; i < pageCount; i++) { const z = pagePointSize(i); sizes.push({ width: z.width * 2, height: z.height * 2 }) }
				win.addPages(probe.file, probe.replace, sizes)
			}
		}
		Component.onCompleted: { const p = Quickshell.env("WACOS_OPEN") || ""; if (p !== "") load(p, true) }

		// ---- Changes, with undo -------------------------------------------------------------------------
		function remember() { undoStack = undoStack.concat([JSON.stringify({ pages: pages, current: current })]).slice(-60); redoStack = [] }
		function undo() { if (undoStack.length === 0) return; redoStack = redoStack.concat([JSON.stringify({ pages: pages, current: current })]); const s = JSON.parse(undoStack[undoStack.length - 1]); undoStack = undoStack.slice(0, -1); pages = s.pages; current = s.current }
		function redo() { if (redoStack.length === 0) return; undoStack = undoStack.concat([JSON.stringify({ pages: pages, current: current })]); const s = JSON.parse(redoStack[redoStack.length - 1]); redoStack = redoStack.slice(0, -1); pages = s.pages; current = s.current }
		function patch(p, keep) { if (!page) return; if (!keep) remember(); const l = pages.slice(); l[current] = Object.assign({}, l[current], p); pages = l }
		function rotate(by) { if (page) patch({ rot: (page.rot + by + 360) % 360 }) }
		function flip(horizontal) { if (!page) return; const side = page.rot % 180 !== 0; if (horizontal !== side) patch({ flipH: !page.flipH }); else patch({ flipV: !page.flipV }) }
		function addMark(m) { patch({ marks: page.marks.concat([m]) }) }
		function applyCrop(r) {
			// r is in parts of what is shown now; marks keep their place on the picture.
			const c = page.crop, n = { x: c.x + r.x * c.w, y: c.y + r.y * c.h, w: r.w * c.w, h: r.h * c.h }
			const move = pt => [(pt[0] - r.x) / r.w, (pt[1] - r.y) / r.h]
			const marks = page.marks.map(m => Object.assign({}, m, { pts: m.pts.map(move), w: m.w / r.w, size: m.size ? m.size / r.h : undefined }))
			patch({ crop: n, marks: marks })
		}
		function movePage(from, to) { if (to < 0 || to >= pages.length) return; remember(); const l = pages.slice(); const [p] = l.splice(from, 1); l.splice(to, 0, p); pages = l; current = to }
		function dropPage(i) { if (pages.length < 2) return; remember(); const l = pages.slice(); l.splice(i, 1); pages = l; current = Math.min(current, l.length - 1) }
		// Shown size of a page, before zoom: its cropped part, turned.
		function shownW(p) { const w = p.w * p.crop.w, h = p.h * p.crop.h; return p.rot % 180 === 0 ? w : h }
		function shownH(p) { const w = p.w * p.crop.w, h = p.h * p.crop.h; return p.rot % 180 === 0 ? h : w }

		// ---- Export -------------------------------------------------------------------------------------
		// Every export first draws the pages as pictures at full size, then hands them to wacos-pdf.
		property var job: null     // { then: fn(files), list: [page index], files: [] }
		function render(indices, then) { job = { then: then, list: indices, files: [] }; renderNext() }
		function renderNext() {
			if (job.files.length >= job.list.length) { const j = job; job = null; outPage.pg = null; j.then(j.files); return }
			outPage.pg = pages[job.list[job.files.length]]
			grabLater.restart()
		}
		Timer {
			id: grabLater; interval: 120
			onTriggered: {
				if (outPage.status === Image.Error) { win.job = null; outPage.pg = null; win.say("That didn't work"); return }
				if (outPage.status !== Image.Ready) { restart(); return }
				const f = "/tmp/wacos-preview-" + Date.now() + "-" + win.job.files.length + ".png"
				const w = Math.min(4000, Math.round(win.shownW(outPage.pg))), h = Math.round(w * win.shownH(outPage.pg) / win.shownW(outPage.pg))
				outPage.grabToImage(r => { r.saveToFile(f); win.job.files.push(f); win.renderNext() }, Qt.size(w, h))
			}
		}
		Process {
			id: tool
			property var temp: []; property string done: ""; property var then: null
			onExited: code => {
				Quickshell.execDetached(["rm", "-f"].concat(temp))
				const next = then; then = null
				if (code === 0 && next) next(); else win.say(code === 0 ? done : "That didn't work")
			}
		}
		function run(cmd, temp, done, then) { tool.command = cmd; tool.temp = temp; tool.done = done; tool.then = then || null; tool.running = true }
		function exportTo(out) {
			const all = pages.map((p, i) => i)
			if (/\.pdf$/i.test(out)) render(all, f => run(["wacos-pdf", "join", out].concat(f), f, "Saved " + out.split("/").pop()))
			else render([current], f => run(["wacos-pdf", "convert", f[0], out], f, "Saved " + out.split("/").pop()))
		}
		function reduceTo(out, kb) {
			if (/\.pdf$/i.test(out)) render(pages.map((p, i) => i), f => run(["wacos-pdf", "reducepdf", out, String(kb)].concat(f), f, "Saved a smaller copy"))
			else render([current], f => run(["wacos-pdf", "reduce", f[0], out, String(kb)], f, "Saved a smaller copy"))
		}
		// The printer gets the file only when it is complete.
		function printAll() {
			const out = "/tmp/wacos-preview-print-" + Date.now() + ".pdf"
			render(pages.map((p, i) => i), f => run(["wacos-pdf", "join", out].concat(f), f, "", () => Qt.callLater(run, ["lp", out], [], "Sent to the printer")))
		}

		// Draws a list of marks on a canvas of the given size.
		function paintMarks(g, marks, W, H) {
			for (const m of marks) {
				const lw = Math.max(1, m.w * W), P = m.pts.map(p => [p[0] * W, p[1] * H])
				g.lineCap = "round"; g.lineJoin = "round"; g.lineWidth = lw
				g.strokeStyle = m.c; g.fillStyle = m.c; g.globalAlpha = m.t === "hl" ? 0.38 : 1
				if (m.t === "pen" || m.t === "hl" || m.t === "sig") {
					for (const s of (m.t === "sig" ? m.strokes.map(st => st.map(p => [(m.pts[0][0] + p[0] * (m.pts[1][0] - m.pts[0][0])) * W, (m.pts[0][1] + p[1] * (m.pts[1][1] - m.pts[0][1])) * H])) : [P])) {
						if (s.length === 0) continue
						g.beginPath(); g.moveTo(s[0][0], s[0][1])
						for (let i = 1; i < s.length; i++) g.lineTo(s[i][0], s[i][1])
						if (s.length === 1) g.lineTo(s[0][0] + 0.1, s[0][1])
						g.stroke()
					}
				} else if (m.t === "line" || m.t === "arrow") {
					g.beginPath(); g.moveTo(P[0][0], P[0][1]); g.lineTo(P[1][0], P[1][1]); g.stroke()
					if (m.t === "arrow") {
						const a = Math.atan2(P[1][1] - P[0][1], P[1][0] - P[0][0]), L = Math.max(10, lw * 4)
						g.beginPath(); g.moveTo(P[1][0], P[1][1]); g.lineTo(P[1][0] - L * Math.cos(a - 0.45), P[1][1] - L * Math.sin(a - 0.45)); g.lineTo(P[1][0] - L * Math.cos(a + 0.45), P[1][1] - L * Math.sin(a + 0.45)); g.closePath(); g.fill()
					}
				} else if (m.t === "rect") {
					g.strokeRect(Math.min(P[0][0], P[1][0]), Math.min(P[0][1], P[1][1]), Math.abs(P[1][0] - P[0][0]), Math.abs(P[1][1] - P[0][1]))
				} else if (m.t === "oval") {
					g.beginPath(); g.ellipse(Math.min(P[0][0], P[1][0]), Math.min(P[0][1], P[1][1]), Math.abs(P[1][0] - P[0][0]), Math.abs(P[1][1] - P[0][1])); g.stroke()
				} else if (m.t === "text") {
					g.font = "600 " + Math.max(6, Math.round(m.size * H)) + "px Inter"; g.textBaseline = "top"
					g.fillText(m.text, P[0][0], P[0][1])
				}
				g.globalAlpha = 1
			}
		}

		// A page as it will be saved: picture, crop, turn, flips, colours, marks.
		component PageView: Item {
			id: pv
			property var pg: null
			property var extra: null          // a mark being drawn
			readonly property int status: img.status
			readonly property bool side: !!pg && pg.rot % 180 !== 0
			readonly property alias turned: turnedItem
			Item {
				id: turnedItem
				anchors.centerIn: parent
				width: pv.side ? pv.height : pv.width; height: pv.side ? pv.width : pv.height
				rotation: pv.pg ? pv.pg.rot : 0
				transform: Scale { origin.x: turnedItem.width / 2; origin.y: turnedItem.height / 2; xScale: pv.pg && pv.pg.flipH ? -1 : 1; yScale: pv.pg && pv.pg.flipV ? -1 : 1 }
				Item {
					id: picture
					anchors.fill: parent; clip: true
					layer.enabled: !!pv.pg && (pv.pg.bright !== 0 || pv.pg.contrast !== 0 || pv.pg.sat !== 0)
					layer.effect: MultiEffect { brightness: pv.pg ? pv.pg.bright : 0; contrast: pv.pg ? pv.pg.contrast : 0; saturation: pv.pg ? pv.pg.sat : 0 }
					Rectangle { anchors.fill: parent; color: "#ffffff"; visible: !!pv.pg && win.isPdf(pv.pg.src) }
					Image {
						id: img
						source: pv.pg ? pv.pg.src : ""
						currentFrame: pv.pg ? pv.pg.frame : 0
						asynchronous: true; mipmap: true; autoTransform: true
						width: pv.pg ? parent.width / pv.pg.crop.w : 0; height: pv.pg ? parent.height / pv.pg.crop.h : 0
						x: pv.pg ? -pv.pg.crop.x * width : 0; y: pv.pg ? -pv.pg.crop.y * height : 0
						sourceSize: pv.pg && win.isPdf(pv.pg.src) ? Qt.size(Math.min(3200, Math.max(600, Math.round(width * 1.5))), 0) : undefined
					}
				}
				Canvas {
					id: ink
					anchors.fill: parent
					property var marks: pv.pg ? pv.pg.marks : []
					property var live: pv.extra
					onMarksChanged: requestPaint(); onLiveChanged: requestPaint()
					onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
					onPaint: { const g = getContext("2d"); g.reset(); win.paintMarks(g, live ? marks.concat([live]) : marks, width, height) }
				}
			}
		}
		Item {
			id: root
			anchors.fill: parent
			focus: true
			Shortcut { sequence: "Ctrl+O"; onActivated: files.open(["png", "jpg", "jpeg", "webp", "gif", "bmp", "tif", "tiff", "pdf"], p => win.load(p, true)) }
			Shortcut { sequence: "Ctrl+Z"; onActivated: win.undo() }
			Shortcut { sequence: "Ctrl+Shift+Z"; onActivated: win.redo() }
			Shortcut { sequence: "Ctrl+="; onActivated: view.zoomBy(1.25) }
			Shortcut { sequence: "Ctrl+-"; onActivated: view.zoomBy(0.8) }
			Shortcut { sequence: "Ctrl+0"; onActivated: win.zoom = 1 }
			Shortcut { sequence: "Ctrl+9"; onActivated: win.zoom = 0 }
			Shortcut { sequence: "Ctrl+R"; onActivated: win.rotate(90) }
			Shortcut { sequence: "Ctrl+L"; onActivated: win.rotate(-90) }
			Shortcut { sequence: "Ctrl+Shift+A"; onActivated: win.markup = !win.markup }
			Shortcut { sequence: "Ctrl+P"; onActivated: win.printAll() }
			Shortcut { sequence: "Ctrl+Shift+S"; onActivated: exportSheet.open = true }
			Shortcut { sequence: "Ctrl+K"; enabled: cropBox.active; onActivated: cropBox.commit() }
			Keys.onPressed: e => {
				if (e.key === Qt.Key_Down || e.key === Qt.Key_Right || e.key === Qt.Key_PageDown) { win.current = Math.min(win.pages.length - 1, win.current + 1); e.accepted = true }
				else if (e.key === Qt.Key_Up || e.key === Qt.Key_Left || e.key === Qt.Key_PageUp) { win.current = Math.max(0, win.current - 1); e.accepted = true }
				else if (e.key === Qt.Key_Return && cropBox.active) cropBox.commit()
				else if (e.key === Qt.Key_Escape) { cropBox.active = false; typing.visible = false }
			}

			// ---- Sidebar: one thumbnail per page ----
			Item {
				id: side
				width: 168; height: parent.height
				x: win.sidebarShown ? 0 : -width
				Behavior on x { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
				SidePanel {}
				ListView {
					id: thumbs
					anchors { fill: parent; topMargin: 52; leftMargin: 18; rightMargin: 10; bottomMargin: 18 }
					clip: true; spacing: 10
					model: win.pages.length
					currentIndex: win.current
					delegate: Item {
						id: th
						required property int index
						readonly property var pg: win.pages[index]
						width: thumbs.width; height: box.height + 20
						Rectangle {
							id: box
							anchors.horizontalCenter: parent.horizontalCenter
							readonly property real k: Math.min((thumbs.width - 24) / win.shownW(th.pg), 150 / win.shownH(th.pg))
							width: win.shownW(th.pg) * k + 8; height: win.shownH(th.pg) * k + 8; radius: 8
							color: th.index === win.current ? Theme.accent : "transparent"
							PageView { anchors { fill: parent; margins: 4 } pg: th.pg }
						}
						Text { anchors { horizontalCenter: parent.horizontalCenter; top: box.bottom; topMargin: 3 } text: th.index + 1; color: th.index === win.current ? Theme.text : Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold } }
						MouseArea {
							anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
							onClicked: e => {
								win.current = th.index
								if (e.button === Qt.RightButton) { const at = mapToItem(root, e.x, e.y); menu.popup(at.x, at.y, [["Move Up", th.index > 0 ? () => win.movePage(th.index, th.index - 1) : null], ["Move Down", th.index < win.pages.length - 1 ? () => win.movePage(th.index, th.index + 1) : null], null, ["Add Pages from File…", () => files.open(["png", "jpg", "jpeg", "webp", "gif", "bmp", "tif", "tiff", "pdf"], p => win.load(p, false))], ["Delete Page", win.pages.length > 1 ? () => win.dropPage(th.index) : null]]) }
							}
						}
					}
					displaced: Transition { NumberAnimation { properties: "y"; duration: Theme.normal; easing.type: Easing.OutCubic } }
				}
			}

			// ---- Toolbar ----
			Item {
				id: bar
				anchors { left: parent.left; right: parent.right; leftMargin: win.sidebarShown ? 168 : win.lightsWidth }
				Behavior on anchors.leftMargin { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
				height: 48
				Row {
					x: 12; y: 8; spacing: 8
					UiGroup { UiTool { icon: "sidebar"; on: win.sidebarShown; onClicked: win.sidebarShown = !win.sidebarShown } }
					UiGroup {
						UiTool { icon: "zoomout"; enabled: !!win.page; onClicked: view.zoomBy(0.8) }
						UiTool { icon: "zoomin"; enabled: !!win.page; onClicked: view.zoomBy(1.25) }
					}
					UiGroup {
						UiTool { icon: "rotate"; enabled: !!win.page; onClicked: win.rotate(-90) }
						UiTool { icon: "flip"; enabled: !!win.page; onClicked: win.flip(true) }
						UiTool { icon: "crop"; enabled: !!win.page; on: cropBox.active; onClicked: { cropBox.active = !cropBox.active; if (cropBox.active) cropBox.reset() } }
						UiTool { icon: "sliders"; enabled: !!win.page; on: adjust.shown; onClicked: adjust.shown = !adjust.shown }
					}
					UiGroup { UiTool { icon: "pen"; enabled: !!win.page; on: win.markup; onClicked: win.markup = !win.markup } }
				}
				Text {
					anchors.centerIn: parent; visible: bar.width > 640
					text: win.flash !== "" ? win.flash : win.title + (win.pages.length > 1 ? "  —  Page " + (win.current + 1) + " of " + win.pages.length : "")
					color: Theme.text; opacity: 0.86; elide: Text.ElideMiddle; width: Math.min(implicitWidth, bar.width - 520)
					font { family: Theme.font; pixelSize: 13; weight: Font.Bold }
				}
				Row {
					anchors { right: parent.right; rightMargin: 12 } y: 8; spacing: 8
					UiGroup {
						UiTool { icon: "undo"; enabled: win.undoStack.length > 0; onClicked: win.undo() }
						UiTool { icon: "redo"; enabled: win.redoStack.length > 0; onClicked: win.redo() }
					}
					UiGroup {
						UiTool { icon: "share"; enabled: !!win.page; onClicked: exportSheet.open = true }
						UiTool {
							icon: "dots"
							onClicked: menu.popup(root.width - 250, 44, [
								["Open…", () => files.open(["png", "jpg", "jpeg", "webp", "gif", "bmp", "tif", "tiff", "pdf"], p => win.load(p, true))],
								["Add Pages from File…", win.page ? () => files.open(["png", "jpg", "jpeg", "webp", "gif", "bmp", "tif", "tiff", "pdf"], p => win.load(p, false)) : null], null,
								["Export…", win.page ? () => exportSheet.open = true : null], ["Reduce File Size…", win.page ? () => reduceSheet.open = true : null], ["Print…", win.page ? () => win.printAll() : null], null,
								["Rotate Left", win.page ? () => win.rotate(-90) : null], ["Rotate Right", win.page ? () => win.rotate(90) : null],
								["Flip Horizontal", win.page ? () => win.flip(true) : null], ["Flip Vertical", win.page ? () => win.flip(false) : null], null,
								["Zoom to Fit", () => win.zoom = 0, win.zoom === 0], ["Actual Size", () => win.zoom = 1, win.zoom === 1]])
						}
					}
				}
				// Markup tools
				Row {
					id: markBar
					x: 12; y: 46; spacing: 8
					visible: opacity > 0.01; opacity: win.markup ? 1 : 0
					Behavior on opacity { NumberAnimation { duration: Theme.normal } }
					UiGroup {
						Repeater {
							model: [["pen", "pen"], ["hl", "highlighter"], ["line", "minus"], ["arrow", "send"], ["rect", "stop"], ["oval", "shape"], ["text", "text"], ["sig", "sign"]]
							UiTool { required property var modelData; icon: modelData[1]; on: win.tool === modelData[0]; onClicked: { win.tool = modelData[0]; cropBox.active = false; if (modelData[0] === "sig" && !db.extra.signature) sigSheet.open = true } }
						}
					}
					UiGroup {
						Repeater {
							model: ["#ff453a", "#ff9f0a", "#ffd60a", "#30d158", "#3b8dff", "#b46bff", "#1c1c1f", "#ffffff"]
							Item {
								required property string modelData
								width: 26; height: 28
								Rectangle { anchors.centerIn: parent; width: Qt.colorEqual(win.ink, parent.modelData) ? 20 : 15; height: width; radius: width / 2; color: parent.modelData; border { width: 1; color: Theme.line } Behavior on width { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } } }
								MouseArea { anchors.fill: parent; onClicked: win.ink = parent.modelData }
							}
						}
					}
					UiGroup {
						Repeater {
							model: 3
							Item {
								required property int index
								width: 30; height: 28
								Rectangle { anchors.centerIn: parent; width: 16; height: 1.5 + index * 2.5; radius: height / 2; color: Theme.text; opacity: win.thick === index ? 1 : 0.4 }
								MouseArea { anchors.fill: parent; onClicked: win.thick = parent.index }
							}
						}
					}
					UiGroup { visible: win.tool === "sig"; UiTool { icon: "pen"; onClicked: sigSheet.open = true } }
				}
			}

			// ---- The page ----
			Flickable {
				id: view
				anchors { fill: parent; leftMargin: win.sidebarShown ? 168 : 0; topMargin: win.markup ? 86 : 48 }
				Behavior on anchors.leftMargin { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
				Behavior on anchors.topMargin { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
				clip: true
				readonly property real fit: win.page ? Math.min((width - 40) / win.shownW(win.page), (height - 40) / win.shownH(win.page), 1.0) : 1
				readonly property real k: win.zoom === 0 ? fit : win.zoom
				function zoomBy(f) { win.zoom = Math.max(0.05, Math.min(8, k * f)) }
				contentWidth: Math.max(width, sheet.width + 40); contentHeight: Math.max(height, sheet.height + 40)
				interactive: !win.markup && !cropBox.active
				boundsBehavior: Flickable.StopAtBounds
				WheelHandler { acceptedModifiers: Qt.ControlModifier; onWheel: e => view.zoomBy(e.angleDelta.y > 0 ? 1.1 : 0.9) }

				Text { visible: !win.page; anchors.centerIn: parent; text: "Open a picture or a PDF with Ctrl+O, or drop one here."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
				Item {
					id: sheet
					visible: !!win.page
					width: win.page ? win.shownW(win.page) * view.k : 0; height: win.page ? win.shownH(win.page) * view.k : 0
					x: (view.contentWidth - width) / 2; y: (view.contentHeight - height) / 2
					Behavior on width { enabled: !view.dragging; NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
					Behavior on height { enabled: !view.dragging; NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
					Rectangle { anchors { fill: parent; margins: -1 } color: "transparent"; border { width: 1; color: Qt.rgba(0, 0, 0, 0.25) } }
					PageView {
						id: live
						anchors.fill: parent; pg: win.page
						// Drawing happens in the turned picture's own space, so marks stay put when it is turned later.
						MouseArea {
							id: draw
							parent: live.turned; anchors.fill: parent
							enabled: win.markup && !cropBox.active
							cursorShape: win.tool === "text" ? Qt.IBeamCursor : Qt.CrossCursor
							readonly property real lw: [0.003, 0.007, 0.014][win.thick] * (win.tool === "hl" ? 3.2 : 1)
							function at(e) { return [Math.max(0, Math.min(1, e.x / width)), Math.max(0, Math.min(1, e.y / height))] }
							onPressed: e => {
								const p = at(e)
								if (typing.visible) { typing.commit(); if (win.tool === "text") return }
									if (win.tool === "text") { typing.place(p, mapToItem(root, e.x, e.y)); return }
								if (win.tool === "sig") {
									const s = db.extra.signature; if (!s) { sigSheet.open = true; return }
									const w = 0.3, h = w * s.ratio * width / height
									win.addMark({ t: "sig", c: String(win.ink), w: 0.004, pts: [[p[0] - w / 2, p[1] - h / 2], [p[0] + w / 2, p[1] + h / 2]], strokes: s.strokes }); return
								}
								live.extra = { t: win.tool, c: String(win.ink), w: lw, pts: win.tool === "pen" || win.tool === "hl" ? [p] : [p, p] }
							}
							onPositionChanged: e => {
								if (!live.extra) return
								const m = live.extra, p = at(e)
								live.extra = Object.assign({}, m, { pts: m.t === "pen" || m.t === "hl" ? m.pts.concat([p]) : [m.pts[0], p] })
							}
							onReleased: { if (live.extra) { win.addMark(live.extra); live.extra = null } }
						}
					}
					// Crop: a frame with four corner handles; the rest dims.
					Item {
						id: cropBox
						anchors.fill: parent
						property bool active: false
						visible: active
						property real cx: 0.1; property real cy: 0.1; property real cw: 0.8; property real ch: 0.8
						function reset() { cx = 0.1; cy = 0.1; cw = 0.8; ch = 0.8 }
						function commit() {
							// The frame is in the shown picture's space; the page keeps its crop in the unturned picture's space.
							const a = live.turned.mapFromItem(cropBox, cx * width, cy * height), b = live.turned.mapFromItem(cropBox, (cx + cw) * width, (cy + ch) * height)
							const W = live.turned.width, H = live.turned.height
							win.applyCrop({ x: Math.min(a.x, b.x) / W, y: Math.min(a.y, b.y) / H, w: Math.abs(b.x - a.x) / W, h: Math.abs(b.y - a.y) / H })
							active = false; win.zoom = 0
						}
						Repeater {
							model: 4
							Rectangle {
								required property int index
								color: Qt.rgba(0, 0, 0, 0.5)
								x: index === 1 ? (cropBox.cx + cropBox.cw) * cropBox.width : index >= 2 ? cropBox.cx * cropBox.width : 0
								y: index === 3 ? (cropBox.cy + cropBox.ch) * cropBox.height : index === 2 ? 0 : 0
								width: index === 0 ? cropBox.cx * cropBox.width : index === 1 ? cropBox.width - x : cropBox.cw * cropBox.width
								height: index < 2 ? cropBox.height : index === 2 ? cropBox.cy * cropBox.height : cropBox.height - y
							}
						}
						Rectangle {
							id: frame
							x: cropBox.cx * cropBox.width; y: cropBox.cy * cropBox.height; width: cropBox.cw * cropBox.width; height: cropBox.ch * cropBox.height
							color: "transparent"; border { width: 1.5; color: "#ffffff" }
							Repeater { model: 2; Rectangle { required property int index; x: (index + 1) * parent.width / 3; width: 1; height: parent.height; color: Qt.rgba(1, 1, 1, 0.35) } }
							Repeater { model: 2; Rectangle { required property int index; y: (index + 1) * parent.height / 3; height: 1; width: parent.width; color: Qt.rgba(1, 1, 1, 0.35) } }
							MouseArea {
								anchors.fill: parent; cursorShape: Qt.SizeAllCursor
								property real sx; property real sy; property real ox; property real oy
								onPressed: e => { const p = mapToItem(cropBox, e.x, e.y); sx = p.x; sy = p.y; ox = cropBox.cx; oy = cropBox.cy }
								onPositionChanged: e => { const p = mapToItem(cropBox, e.x, e.y); cropBox.cx = Math.max(0, Math.min(1 - cropBox.cw, ox + (p.x - sx) / cropBox.width)); cropBox.cy = Math.max(0, Math.min(1 - cropBox.ch, oy + (p.y - sy) / cropBox.height)) }
								onDoubleClicked: cropBox.commit()
							}
						}
						Repeater {
							model: 4
							Rectangle {
								id: grip
								required property int index
								readonly property bool atRight: index % 2 === 1
								readonly property bool atBottom: index >= 2
								x: (cropBox.cx + (atRight ? cropBox.cw : 0)) * cropBox.width - 8; y: (cropBox.cy + (atBottom ? cropBox.ch : 0)) * cropBox.height - 8
								width: 16; height: 16; radius: 8; color: "#ffffff"; border { width: 1; color: Qt.rgba(0, 0, 0, 0.3) }
								MouseArea {
									anchors { fill: parent; margins: -6 }
									onPositionChanged: e => {
										const p = mapToItem(cropBox, e.x, e.y), px = Math.max(0, Math.min(1, p.x / cropBox.width)), py = Math.max(0, Math.min(1, p.y / cropBox.height))
										const x2 = cropBox.cx + cropBox.cw, y2 = cropBox.cy + cropBox.ch
										if (grip.atRight) cropBox.cw = Math.max(0.04, px - cropBox.cx); else { const nx = Math.min(px, x2 - 0.04); cropBox.cw = x2 - nx; cropBox.cx = nx }
										if (grip.atBottom) cropBox.ch = Math.max(0.04, py - cropBox.cy); else { const ny = Math.min(py, y2 - 0.04); cropBox.ch = y2 - ny; cropBox.cy = ny }
									}
								}
							}
						}
					}
				}
			}
			// Crop buttons
			Row {
				anchors { horizontalCenter: view.horizontalCenter; bottom: parent.bottom; bottomMargin: 16 } spacing: 8
				visible: opacity > 0.01; opacity: cropBox.active ? 1 : 0
				Behavior on opacity { NumberAnimation { duration: Theme.normal } }
				UiButton { text: "Cancel"; onClicked: cropBox.active = false }
				UiButton { text: "Crop"; kind: "accent"; onClicked: cropBox.commit() }
			}

			// Typing a text mark
			Rectangle {
				id: typing
				visible: false
				property var at: [0, 0]
				width: Math.max(140, typeIn.implicitWidth + 20); height: 30; radius: 8; z: 60
				color: Theme.dark ? Qt.rgba(0.16, 0.165, 0.19, 0.97) : "#ffffff"; border { width: 2; color: Theme.accent }
				function place(p, where) { at = p; x = Math.min(root.width - width - 8, where.x); y = where.y - 4; typeIn.text = ""; visible = true; typeIn.forceActiveFocus() }
				function commit() { if (visible && typeIn.text.trim() !== "") win.addMark({ t: "text", c: String(win.ink), w: 0, pts: [at], text: typeIn.text, size: [0.025, 0.04, 0.065][win.thick] }); visible = false; root.forceActiveFocus() }
				TextInput { id: typeIn; anchors { fill: parent; leftMargin: 8; rightMargin: 8 } verticalAlignment: TextInput.AlignVCenter; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 14 } onAccepted: typing.commit(); Keys.onEscapePressed: typing.visible = false }
			}

			// Colour adjustment
			Rectangle {
				id: adjust
				property bool shown: false
				visible: opacity > 0.01; opacity: shown && !!win.page ? 1 : 0; scale: shown ? 1 : 0.96; transformOrigin: Item.Top
				Behavior on opacity { NumberAnimation { duration: Theme.fast } }
				Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
				x: bar.anchors.leftMargin + 60; y: 46; z: 55; width: 250; height: 196; radius: 18
				color: Theme.dark ? Qt.rgba(0.16, 0.165, 0.19, 0.97) : Qt.rgba(0.97, 0.975, 0.98, 0.97); border { width: 1; color: Theme.line }
				property bool busy: false
				Column {
					x: 14; y: 12; width: parent.width - 28; spacing: 4
					Repeater {
						model: [["Exposure", "bright", 0.6], ["Contrast", "contrast", 0.8], ["Saturation", "sat", 1]]
						Column {
							id: adj
							required property var modelData
							width: parent.width
							Text { text: adj.modelData[0]; color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold } }
							UiSlider {
								width: parent.width; from: -adj.modelData[2]; to: adj.modelData[2]; neutral: 0
								value: win.page ? win.page[adj.modelData[1]] : 0
								onMoved: v => { const p = {}; p[adj.modelData[1]] = Math.abs(v) < 0.02 ? 0 : v; win.patch(p, adjust.busy); adjust.busy = true; settle.restart() }
							}
						}
					}
					Row {
						spacing: 8; topPadding: 4
						UiButton { text: "Black & White"; height: 26; fontSize: 11; onClicked: win.patch({ sat: -1 }) }
						UiButton { text: "Reset"; height: 26; fontSize: 11; onClicked: win.patch({ bright: 0, contrast: 0, sat: 0 }) }
					}
				}
				// One undo step for a whole drag of a slider.
				Timer { id: settle; interval: 600; onTriggered: adjust.busy = false }
			}

			// The page being exported, drawn at full size beside the window.
			PageView { id: outPage; x: -9000; width: pg ? Math.min(4000, win.shownW(pg)) : 10; height: pg ? width * win.shownH(pg) / win.shownW(pg) : 10; visible: !!pg }

			DropArea {
				anchors.fill: parent
				onDropped: d => { if (d.hasUrls) for (let i = 0; i < d.urls.length; i++) win.load(decodeURIComponent(String(d.urls[i]).replace("file://", "")), win.pages.length === 0 && i === 0) }
			}

			UiSheet {
				id: exportSheet
				cardWidth: 400; cardHeight: 210
				property int kind: 0
				readonly property var kinds: ["png", "jpg", "pdf", "webp", "tiff", "bmp", "gif"]
				Text { x: 20; y: 16; text: "Export"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.Bold } }
				Text { x: 20; y: 50; text: "Format"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
				UiSeg { x: 20; y: 72; model: exportSheet.kinds.map(k => k.toUpperCase()); pad: 9; fontSize: 11; current: exportSheet.kind; onPicked: i => exportSheet.kind = i }
				Text { x: 20; y: 116; width: parent.width - 40; wrapMode: Text.WordWrap; text: exportSheet.kinds[exportSheet.kind] === "pdf" ? "All " + win.pages.length + " page" + (win.pages.length === 1 ? "" : "s") + ", each saved as a picture." : "The page shown, with its markup and adjustments."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
				Row {
					anchors { right: parent.right; bottom: parent.bottom; margins: 14 } spacing: 8
					UiButton { text: "Cancel"; onClicked: exportSheet.close() }
					UiButton { text: "Continue"; kind: "accent"; onClicked: { exportSheet.close(); files.save(win.title.replace(/\.[^.]+$/, "") + " copy", [exportSheet.kinds[exportSheet.kind]], p => win.exportTo(p)) } }
				}
			}
			UiSheet {
				id: reduceSheet
				cardWidth: 400; cardHeight: 220
				property int kb: 200
				Text { x: 20; y: 16; text: "Reduce File Size"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.Bold } }
				Text { x: 20; y: 48; width: parent.width - 40; wrapMode: Text.WordWrap; text: "Saves a smaller copy for upload forms. The original is not changed."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
				Text { x: 20; y: 96; text: "No larger than"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
				UiSeg { x: 120; y: 88; model: ["50 KB", "100 KB", "200 KB", "500 KB", "1 MB"]; pad: 8; fontSize: 11; current: 2; onPicked: i => reduceSheet.kb = [50, 100, 200, 500, 1024][i] }
				Row {
					anchors { right: parent.right; bottom: parent.bottom; margins: 14 } spacing: 8
					UiButton { text: "Cancel"; onClicked: reduceSheet.close() }
					UiButton { text: "Continue"; kind: "accent"; onClicked: { reduceSheet.close(); files.save(win.title.replace(/\.[^.]+$/, "") + " small", [win.pages.length > 1 || win.isPdf(win.path) ? "pdf" : "jpg"], p => win.reduceTo(p, reduceSheet.kb)) } }
				}
			}
			// Drawing a signature, kept for next time.
			UiSheet {
				id: sigSheet
				cardWidth: 460; cardHeight: 290
				property var strokes: []
				onOpenChanged: if (open) { strokes = []; pad.requestPaint() }
				Text { x: 20; y: 16; text: "Signature"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.Bold } }
				Rectangle {
					x: 20; y: 50; width: parent.width - 40; height: 170; radius: 14; color: Theme.fill
					Rectangle { x: 20; y: parent.height - 40; width: parent.width - 40; height: 1; color: Theme.line }
					Text { visible: sigSheet.strokes.length === 0; anchors.centerIn: parent; text: "Sign here with the pointer"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
					Canvas {
						id: pad
						anchors.fill: parent
						onPaint: { const g = getContext("2d"); g.reset(); win.paintMarks(g, sigSheet.strokes.map(s => ({ t: "pen", c: String(Theme.text), w: 0.006, pts: s })), width, height) }
						MouseArea {
							anchors.fill: parent
							onPressed: e => { sigSheet.strokes = sigSheet.strokes.concat([[[e.x / width, e.y / height]]]); pad.requestPaint() }
							onPositionChanged: e => { const l = sigSheet.strokes.slice(); l[l.length - 1] = l[l.length - 1].concat([[e.x / width, e.y / height]]); sigSheet.strokes = l; pad.requestPaint() }
						}
					}
				}
				UiButton { anchors { left: parent.left; bottom: parent.bottom; margins: 14 } text: "Clear"; onClicked: { sigSheet.strokes = []; pad.requestPaint() } }
				Row {
					anchors { right: parent.right; bottom: parent.bottom; margins: 14 } spacing: 8
					UiButton { text: "Cancel"; onClicked: sigSheet.close() }
					UiButton {
						text: "Done"; kind: "accent"; enabled: sigSheet.strokes.length > 0
						onClicked: {
							// Trim to the drawn area so the signature can be placed at any size.
							let x0 = 1, y0 = 1, x1 = 0, y1 = 0
							for (const s of sigSheet.strokes) for (const p of s) { x0 = Math.min(x0, p[0]); y0 = Math.min(y0, p[1]); x1 = Math.max(x1, p[0]); y1 = Math.max(y1, p[1]) }
							const w = Math.max(0.01, x1 - x0), h = Math.max(0.01, y1 - y0)
							const e = Object.assign({}, db.extra); e.signature = { ratio: (h * pad.height) / (w * pad.width), strokes: sigSheet.strokes.map(s => s.map(p => [(p[0] - x0) / w, (p[1] - y0) / h])) }; db.extra = e
							win.tool = "sig"; sigSheet.close()
						}
					}
				}
			}
			UiFilePanel { id: files }
			UiMenu { id: menu }
		}
	}
}
