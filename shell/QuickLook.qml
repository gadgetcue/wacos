import "lib/Paths.js" as Paths
import QtQuick
import Quickshell
import Quickshell.Io

// Quick Look, after MacDock's: its own floating glass panel. Space or Esc closes it, the arrow keys go to the
// next and previous file, Return opens the file, and the picture tools sit in the header.
// Shows pictures (zoom with the wheel or a pinch, drag to pan, rotate), animated GIFs, PDFs, video and sound,
// text and code, the contents of folders and archives, and for anything else its icon, kind, size and date.
AppWindow {
	id: ql
	property var list: []          // paths the arrow keys walk through
	property int index: 0
	readonly property string file: list.length > 0 ? list[Math.max(0, Math.min(list.length - 1, index))] : ""
	readonly property string name: file.split("/").pop()
	readonly property string ext: name.lastIndexOf(".") > 0 ? name.split(".").pop().toLowerCase() : ""
	signal moved(string path)      // the file on show changed
	signal openFile(string path)

	readonly property string kind: {
		if (file === "") return "none"
		if (info.dir) return "folder"
		if (/^(png|jpe?g|webp|bmp|svg|ico|tiff?|avif|heic)$/.test(ext)) return "image"
		if (ext === "gif") return "gif"
		if (ext === "pdf") return "pdf"
		if (/^(mp4|m4v|mov|mkv|webm|avi|ogv|mpe?g)$/.test(ext)) return "video"
		if (/^(mp3|m4a|aac|flac|wav|ogg|oga|opus|wma)$/.test(ext)) return "audio"
		if (/^(zip|tar|gz|tgz|bz2|xz|zst|7z|rar|jar|apk|deb|iso|dmg)$/.test(ext)) return "archive"
		if (/^(txt|md|json|sh|py|js|ts|qml|c|h|cc|cpp|hpp|rs|go|java|kt|swift|rb|php|pl|lua|html?|css|xml|ya?ml|toml|ini|conf|cfg|log|csv|tsv|desktop|service|plist|srt|tex|sql|diff|patch)$/.test(ext) || info.text) return "text"
		return "other"
	}

	function show(paths, at) { list = paths; index = Math.max(0, at); visible = true; pop.restart() }
	function hide() { if (media.item) media.item.stop(); visible = false }
	function step(by) {
		const n = Math.max(0, Math.min(list.length - 1, index + by))
		if (n === index) return
		index = n; moved(file); pop.restart()
	}
	function size(b) { return b < 1024 ? b + " bytes" : b < 1048576 ? (b / 1024).toFixed(0) + " KB" : b < 1073741824 ? (b / 1048576).toFixed(1) + " MB" : (b / 1073741824).toFixed(2) + " GB" }

	title: name
	visible: false
	quitOnClose: false
	onShut: hide()
	head: 46
	canMinimise: false
	implicitWidth: 880; implicitHeight: 620
	minimumSize: Qt.size(420, 320)
	onFileChanged: { zoom = 1; turn = 0; panX = 0; panY = 0; info.read() }

	// What the file is: folder or not, size, date, whether it reads as text; and the listing of a folder or archive.
	QtObject {
		id: info
		property bool dir: false
		property bool text: false
		property real bytes: 0
		property string date: ""
		property string listing: ""
		function read() { dir = false; text = false; listing = ""; if (ql.file !== "") { stat.running = false; stat.running = true } }
	}
	Process {
		id: stat
		command: ["sh", "-c", 'f="$1"; if [ -d "$f" ]; then echo "d|$(du -sb "$f" 2>/dev/null | cut -f1)|$(date -r "$f" "+%-d %B %Y at %H:%M")|0"; else t=0; file -b --mime-type "$f" 2>/dev/null | grep -q "^text/" && t=1; echo "f|$(stat -c %s "$f")|$(date -r "$f" "+%-d %B %Y at %H:%M")|$t"; fi', "sh", ql.file]
		stdout: StdioCollector {
			onStreamFinished: {
				const p = text.trim().split("|")
				info.dir = p[0] === "d"; info.bytes = Number(p[1] || 0); info.date = p[2] || ""; info.text = p[3] === "1"
				if (ql.kind === "folder" || ql.kind === "archive") { lister.running = false; lister.running = true }
			}
		}
	}
	Process {
		id: lister
		command: ql.kind === "folder" ? ["sh", "-c", 'ls -1A --group-directories-first "$1" | head -400', "sh", ql.file]
			: ["sh", "-c", '(bsdtar -tf "$1" 2>/dev/null || unzip -Z1 "$1" 2>/dev/null) | head -400', "sh", ql.file]
		stdout: StdioCollector { onStreamFinished: info.listing = text }
	}
	// Only the start of a text is read: a log of several gigabytes must not be taken into memory.
	property string textShown: ""
	readonly property string textPath: visible && kind === "text" ? file : ""
	onTextPathChanged: { textShown = ""; head.running = false; if (textPath !== "") { head.command = ["head", "-c", "200000", "--", textPath]; head.running = true } }
	Process { id: head; stdout: StdioCollector { onStreamFinished: ql.textShown = text } }

	// Picture state
	property real zoom: 1
	property int turn: 0
	property real panX: 0
	property real panY: 0

	Shortcut { sequences: ["Escape", "Space"]; onActivated: ql.hide() }
	Shortcut { sequences: ["Right", "Down"]; onActivated: ql.step(1) }
	Shortcut { sequences: ["Left", "Up"]; onActivated: ql.step(-1) }
	Shortcut { sequences: ["Return", "Enter"]; onActivated: { const f = ql.file; ql.hide(); ql.openFile(f) } }
	Shortcut { sequences: ["Ctrl+=", "Ctrl++"]; onActivated: ql.zoom = Math.min(8, ql.zoom * 1.25) }
	Shortcut { sequence: "Ctrl+-"; onActivated: ql.zoom = Math.max(1, ql.zoom / 1.25) }
	Shortcut { sequence: "Ctrl+0"; onActivated: { ql.zoom = 1; ql.panX = 0; ql.panY = 0 } }
	Shortcut { sequence: "Ctrl+R"; onActivated: ql.turn = (ql.turn + 90) % 360 }
	Shortcut { sequence: "Ctrl+F"; onActivated: ql.maximized = !ql.maximized }

	// Header buttons, right of the title: rotate (pictures), full size, Open.
	Row {
		parent: ql.contentItem
		z: 101
		anchors { right: parent.right; rightMargin: 12 }
		y: 8; height: 30; spacing: 8
		component Btn: Rectangle {
			id: b
			property string icon: ""
			property string label: ""
			signal clicked()
			width: label ? t.implicitWidth + 26 : 30; height: 30; radius: 15
			color: m.pressed ? Theme.fillStrong : m.containsMouse ? Theme.fillStrong : Theme.fill
			Ico { visible: b.icon !== ""; anchors.centerIn: parent; size: 16; name: b.icon; color: Theme.text }
			Text { id: t; visible: b.label !== ""; anchors.centerIn: parent; text: b.label; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
			MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: b.clicked() }
		}
		Text {
			visible: ql.list.length > 1
			anchors.verticalCenter: parent.verticalCenter
			text: (ql.index + 1) + " of " + ql.list.length; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 }
		}
		Btn { visible: ql.kind === "image" && Prefs.opt("quicklook-tools", true) !== false; icon: "rotate"; onClicked: ql.turn = (ql.turn + 90) % 360 }
		Btn { icon: "expand"; onClicked: ql.maximized = !ql.maximized }
		Btn { label: ql.kind === "folder" ? "Open Folder" : "Open"; onClicked: { const f = ql.file; ql.hide(); ql.openFile(f) } }
	}

	Item {
		id: stage
		anchors { fill: parent; margins: 12; topMargin: 4 }
		clip: true
		// A new file eases in: a short fade with a slight zoom, never from nothing.
		ParallelAnimation {
			id: pop
			NumberAnimation { target: stage; property: "opacity"; from: 0.2; to: 1; duration: Theme.motion ? 160 : 0; easing.type: Easing.OutCubic }
			NumberAnimation { target: stage; property: "scale"; from: 0.965; to: 1; duration: Theme.motion ? 200 : 0; easing.type: Easing.OutCubic }
		}

		// Pictures
		Item {
			id: pic
			visible: ql.kind === "image" || ql.kind === "gif"
			anchors.fill: parent
			Image {
				id: still
				visible: ql.kind === "image"
				anchors.centerIn: parent
				anchors.horizontalCenterOffset: ql.panX; anchors.verticalCenterOffset: ql.panY
				width: (ql.turn % 180 ? parent.height : parent.width); height: (ql.turn % 180 ? parent.width : parent.height)
				source: visible ? Paths.url(ql.file) : ""
				fillMode: Image.PreserveAspectFit; asynchronous: true; mipmap: true
				sourceSize: Qt.size(2880, 2880)
				scale: ql.zoom; rotation: ql.turn
				Behavior on rotation { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
			}
			AnimatedImage {
				visible: ql.kind === "gif"
				anchors.centerIn: parent
				width: parent.width; height: parent.height
				source: visible ? Paths.url(ql.file) : ""
				fillMode: Image.PreserveAspectFit; scale: ql.zoom; playing: visible
			}
			MouseArea {
				anchors.fill: parent
				property real sx: 0
				property real sy: 0
				cursorShape: ql.zoom > 1 ? (pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor) : Qt.ArrowCursor
				onPressed: e => { sx = e.x - ql.panX; sy = e.y - ql.panY }
				onPositionChanged: e => { if (pressed && ql.zoom > 1) { const mx = width * (ql.zoom - 1) / 2, my = height * (ql.zoom - 1) / 2; ql.panX = Math.max(-mx, Math.min(mx, e.x - sx)); ql.panY = Math.max(-my, Math.min(my, e.y - sy)) } }
				onDoubleClicked: { if (ql.zoom > 1) { ql.zoom = 1; ql.panX = 0; ql.panY = 0 } else ql.zoom = 2 }
				onWheel: e => {
					const z = Math.max(1, Math.min(8, ql.zoom * (e.angleDelta.y > 0 ? 1.12 : 1 / 1.12)))
					// keep what is under the pointer in place
					const k = z / ql.zoom, cx = e.x - width / 2, cy = e.y - height / 2
					ql.panX = z === 1 ? 0 : cx - (cx - ql.panX) * k; ql.panY = z === 1 ? 0 : cy - (cy - ql.panY) * k
					ql.zoom = z
				}
			}
			PinchHandler {
				target: null
				onScaleChanged: delta => ql.zoom = Math.max(1, Math.min(8, ql.zoom * delta))
			}
		}

		// PDF and media load only when needed, so a missing module costs nothing else.
		Loader {
			anchors.fill: parent
			active: ql.visible && ql.kind === "pdf"
			source: active ? "QuickLookPdf.qml" : ""
			onLoaded: item.file = Qt.binding(() => ql.file)
		}
		Loader {
			id: media
			anchors.fill: parent
			active: ql.visible && (ql.kind === "video" || ql.kind === "audio")
			source: active ? "QuickLookMedia.qml" : ""
			onLoaded: { item.video = Qt.binding(() => ql.kind === "video"); item.file = Qt.binding(() => ql.file) }
		}

		// Text and code
		Flickable {
			visible: ql.kind === "text"
			anchors.fill: parent; clip: true
			contentHeight: body.implicitHeight + 16
			boundsBehavior: Flickable.StopAtBounds
			Text {
				id: body
				x: 6; y: 6; width: parent.width - 12
				wrapMode: Text.WrapAnywhere
				text: ql.kind === "text" ? ql.textShown : ""; textFormat: Text.PlainText
				color: Theme.text; font { family: "monospace"; pixelSize: 13 }
			}
		}

		// Folders and archives: icon, facts, then what is inside.
		Item {
			visible: ql.kind === "folder" || ql.kind === "archive" || ql.kind === "other"
			anchors.fill: parent
			Row {
				id: facts
				anchors { left: parent.left; top: parent.top; margins: 14 }
				spacing: 18
				AppIcon { size: 96; icon: ql.kind === "folder" ? "wacos-files" : ql.kind === "archive" ? "ark" : "wacos-plain" }
				Column {
					anchors.verticalCenter: parent.verticalCenter; spacing: 4
					Text { text: ql.name; textFormat: Text.PlainText; color: Theme.text; font { family: Theme.font; pixelSize: 17; weight: Font.Bold } }
					Text { text: (ql.kind === "folder" ? "Folder" : ql.kind === "archive" ? ql.ext.toUpperCase() + " archive" : ql.ext ? ql.ext.toUpperCase() + " file" : "Document") + " · " + ql.size(info.bytes); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
					Text { text: "Modified " + info.date; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
				}
			}
			Flickable {
				visible: info.listing !== ""
				anchors { left: parent.left; right: parent.right; top: facts.bottom; bottom: parent.bottom; margins: 14 }
				clip: true; contentHeight: names.implicitHeight; boundsBehavior: Flickable.StopAtBounds
				Text { id: names; width: parent.width; textFormat: Text.PlainText; text: info.listing; color: Theme.text; lineHeight: 1.25; elide: Text.ElideRight; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
			}
		}
	}
}
