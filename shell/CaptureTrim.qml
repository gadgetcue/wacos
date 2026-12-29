import "lib/Paths.js" as Paths
import QtQuick
import Quickshell
import Quickshell.Io

// Trim a recording, as in Photos: a preview, a filmstrip with two handles, turn, flip, crop and
// sound, saved as a new video beside the old one.
AppWindow {
	id: win
	readonly property string file: Quickshell.env("WACOS_CAPTURE_FILE") || ""
	readonly property string work: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/wacos-trim"
	title: "Edit " + file.slice(file.lastIndexOf("/") + 1)
	head: 36
	implicitWidth: 720
	implicitHeight: 570
	minimumSize: Qt.size(720, 570)
	maximumSize: Qt.size(720, 570)
	canZoom: false

	property real length: 0
	property real from: 0          // parts of the length
	property real to: 1
	property int turn: 0
	property bool flip: false
	property int crop: 0
	property bool mute: false
	property string status: "Loading…"
	property int ready: 0          // goes up to reload the filmstrip
	property real shownAt: 0
	property string peekFile: ""
	property real wanted: -1
	readonly property var crops: [["Off", ""], ["Square", "1:1"], ["16:9", "16:9"], ["9:16", "9:16"], ["4:3", "4:3"]]

	// The picture under the handle; while one is being read, only the latest wish is kept.
	function peek(part) { wanted = part * Math.max(0, length - 0.1); if (!grab.running) next() }
	function next() {
		if (wanted < 0) return
		shownAt = wanted; wanted = -1
		grab.out = work + "/peek-" + (shownAt * 1000).toFixed(0) + ".jpg"
		grab.command = ["wacos-capture", "frame", file, grab.out, String(shownAt), "720"]
		grab.running = true
	}
	Process { id: grab; property string out; onExited: code => { if (code === 0) { win.peekFile = out; win.status = "" } win.next() } }
	Process {
		running: true
		command: ["sh", "-c", "mkdir -p \"$1\" && rm -f \"$1\"/*.jpg; d=$(ffprobe -v error -show_entries format=duration -of csv=p=0 \"$0\") || exit 1; echo \"$d\"; " +
			"for i in 0 1 2 3 4 5 6 7 8 9; do ffmpeg -v error -nostdin -ss $(awk \"BEGIN{print $d*$i/10}\") -i \"$0\" -frames:v 1 -vf scale=-2:80 \"$1/strip$i.jpg\"; done", win.file, win.work]
		stdout: StdioCollector {
			onStreamFinished: {
				win.length = Number(text.trim()) || 0
				if (win.length > 0) { win.ready = 1; win.peek(0) } else win.status = "This video can’t be opened"
			}
		}
	}
	function time(s) { return Math.floor(s / 60) + ":" + (s % 60 < 10 ? "0" : "") + (s % 60).toFixed(1) }
	Process {
		id: save
		onExited: code => win.status = code === 0 ? "Saved beside the original" : "Couldn’t save the edited video"
	}
	function store() {
		const c = ["wacos-capture", "trim", file, file.replace(/(\.mp4)?$/, " (edited).mp4"), String(from * length), String(to * length)]
		if (mute) c.push("--mute")
		if (flip) c.push("--flip")
		if (turn) c.push("--turn", String(turn))
		if (crop) c.push("--crop", crops[crop][1])
		status = "Saving…"; save.command = c; save.running = true
	}

	component Btn: Rectangle {
		id: b
		property string text
		property bool primary: false
		signal picked()
		width: Math.max(82, l.implicitWidth + 26); height: 30; radius: 15
		color: primary ? Theme.accent : bm.containsMouse ? Theme.fillStrong : Theme.fill
		opacity: enabled ? (bm.pressed ? 0.8 : 1) : 0.45
		Text { id: l; anchors.centerIn: parent; text: b.text; color: b.primary ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
		MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; onClicked: b.picked() }
	}

	Item {
		anchors.fill: parent
		Rectangle {
			x: 20; y: 6; width: parent.width - 40; height: 340; radius: 10; color: "#000000"; clip: true
			Image {
				id: view
				readonly property bool side: win.turn % 180 !== 0
				anchors.centerIn: parent
				width: side ? parent.height : parent.width; height: side ? parent.width : parent.height
				source: win.peekFile ? Paths.url(win.peekFile) : ""
				cache: false
				fillMode: Image.PreserveAspectFit
				mirror: win.flip
				rotation: win.turn
			}
			// The part a crop keeps.
			Rectangle {
				visible: win.crop > 0 && view.paintedWidth > 0
				readonly property real pw: view.side ? view.paintedHeight : view.paintedWidth
				readonly property real ph: view.side ? view.paintedWidth : view.paintedHeight
				readonly property var r: win.crops[win.crop][1].split(":").map(Number)
				anchors.centerIn: parent
				width: r.length === 2 ? Math.min(pw, ph * r[0] / r[1]) : 0; height: r.length === 2 ? Math.min(ph, pw * r[1] / r[0]) : 0
				color: "transparent"; border { width: 1.5; color: "#ffd60a" }
			}
		}
		Item {
			id: strip
			x: 34; y: 358; width: parent.width - 68; height: 46
			Row {
				anchors.fill: parent
				Repeater {
					model: 10
					Image { required property int index; width: strip.width / 10; height: 46; clip: true; cache: false; fillMode: Image.PreserveAspectCrop; source: win.ready ? Paths.url(win.work + "/strip" + index + ".jpg") : "" }
				}
			}
			Rectangle { width: win.from * parent.width; height: parent.height; color: Qt.rgba(0, 0, 0, 0.6) }
			Rectangle { x: win.to * parent.width; width: parent.width - x; height: parent.height; color: Qt.rgba(0, 0, 0, 0.6) }
			Rectangle { x: win.from * parent.width; width: (win.to - win.from) * parent.width; height: parent.height; color: "transparent"; border { width: 3; color: "#ffd60a" } }
			Repeater {
				model: 2
				Rectangle {
					id: handle
					required property int index
					x: (index === 0 ? win.from : win.to) * strip.width - (index === 0 ? 12 : 0)
					width: 12; height: strip.height; radius: 4; color: "#ffd60a"
					Rectangle { anchors.centerIn: parent; width: 2; height: 18; radius: 1; color: "#6b5900" }
					MouseArea {
						anchors { fill: parent; margins: -6 }
						preventStealing: true
						onPositionChanged: e => {
							const p = Math.max(0, Math.min(1, mapToItem(strip, e.x, 0).x / strip.width)), gap = win.length > 0 ? Math.min(0.5, 0.5 / win.length) : 0
							if (handle.index === 0) win.from = Math.min(p, win.to - gap); else win.to = Math.max(p, win.from + gap)
							win.peek(handle.index === 0 ? win.from : win.to)
						}
					}
				}
			}
		}
		Text { x: 20; y: 412; text: win.time(win.from * win.length) + " – " + win.time(win.to * win.length); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12; features: ({ tnum: 1 }) } }
		Text { anchors.right: parent.right; anchors.rightMargin: 20; y: 412; text: win.status; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
		Row {
			x: 20; y: 440; spacing: 8
			Btn { text: "Rotate"; onPicked: win.turn = (win.turn + 90) % 360 }
			Btn { text: "Flip"; onPicked: win.flip = !win.flip }
			Btn { text: "Crop: " + win.crops[win.crop][0]; onPicked: win.crop = (win.crop + 1) % win.crops.length }
			Btn { text: win.mute ? "Muted" : "Sound On"; onPicked: win.mute = !win.mute }
			Btn { text: "Reset"; onPicked: { win.turn = 0; win.crop = 0; win.flip = false; win.mute = false; win.from = 0; win.to = 1; win.peek(0) } }
		}
		Btn { x: 20; y: 486; text: "Save Frame"; onPicked: { win.status = "Saving frame…"; still.command = ["wacos-capture", "frame", win.file, win.file.replace(/(\.mp4)?$/, " frame " + win.shownAt.toFixed(1) + ".png"), String(win.shownAt)]; still.running = true } }
		Process { id: still; onExited: code => win.status = code === 0 ? "Frame saved" : "Couldn’t save the frame" }
		Row {
			anchors { right: parent.right; rightMargin: 20 }
			y: 486; spacing: 8
			Btn { text: "Cancel"; onPicked: win.closeNow() }
			Btn { text: "Save Copy"; primary: true; enabled: win.length > 0 && !save.running; onPicked: win.store() }
		}
	}
}
