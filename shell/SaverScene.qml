import "lib/Paths.js" as Paths
import "lib/Widgets.js" as W
import QtQuick
import Quickshell.Io

// The screen saver's scenes. Each is drawn once and then only moved, turned and faded, so a frame costs very little.
//   drift      soft colour clouds over a deep background
//   arabesque  rosettes of fine lines, turning and breathing
//   clock      the time and date over a dimmed Drift
//   photos     the person's photo folder, each picture with a slow zoom
//   video      the person's own video, silent
//   wallpaper  the desktop's own picture or clip
Item {
	id: scene
	property string style: "drift"
	property bool primary: true
	readonly property bool moving: Theme.motion

	// ---------- Drift ----------
	component Cloud: Canvas {
		id: cloud
		property color tint: "#3b8dff"
		property real fromX: 0
		property real toX: 0
		property real fromY: 0
		property real toY: 0
		property int period: 40000
		width: scene.height * 1.1; height: width
		onPaint: {
			const c = getContext("2d"), r = width / 2
			c.reset()
			const g = c.createRadialGradient(r, r, 0, r, r, r)
			g.addColorStop(0, Qt.rgba(tint.r, tint.g, tint.b, 0.85))
			g.addColorStop(0.55, Qt.rgba(tint.r, tint.g, tint.b, 0.28))
			g.addColorStop(1, Qt.rgba(tint.r, tint.g, tint.b, 0))
			c.fillStyle = g
			c.fillRect(0, 0, width, height)
		}
		x: fromX - width / 2; y: fromY - height / 2
		SequentialAnimation on x {
			running: scene.moving; loops: Animation.Infinite
			NumberAnimation { from: cloud.fromX - cloud.width / 2; to: cloud.toX - cloud.width / 2; duration: cloud.period; easing.type: Easing.InOutSine }
			NumberAnimation { from: cloud.toX - cloud.width / 2; to: cloud.fromX - cloud.width / 2; duration: cloud.period; easing.type: Easing.InOutSine }
		}
		SequentialAnimation on y {
			running: scene.moving; loops: Animation.Infinite
			NumberAnimation { from: cloud.fromY - cloud.height / 2; to: cloud.toY - cloud.height / 2; duration: cloud.period * 0.73; easing.type: Easing.InOutSine }
			NumberAnimation { from: cloud.toY - cloud.height / 2; to: cloud.fromY - cloud.height / 2; duration: cloud.period * 0.73; easing.type: Easing.InOutSine }
		}
		SequentialAnimation on scale {
			running: scene.moving; loops: Animation.Infinite
			NumberAnimation { from: 0.85; to: 1.2; duration: cloud.period * 0.6; easing.type: Easing.InOutSine }
			NumberAnimation { from: 1.2; to: 0.85; duration: cloud.period * 0.6; easing.type: Easing.InOutSine }
		}
	}
	component Drift: Rectangle {
		color: "#060814"
		clip: true
		Cloud { tint: "#2b6ff2"; fromX: scene.width * 0.15; toX: scene.width * 0.6; fromY: scene.height * 0.3; toY: scene.height * 0.75; period: 46000 }
		Cloud { tint: "#b06cff"; fromX: scene.width * 0.85; toX: scene.width * 0.35; fromY: scene.height * 0.2; toY: scene.height * 0.6; period: 38000 }
		Cloud { tint: "#16c5d8"; fromX: scene.width * 0.5; toX: scene.width * 0.9; fromY: scene.height * 0.9; toY: scene.height * 0.35; period: 52000 }
		Cloud { tint: "#ff5fa2"; fromX: scene.width * 0.05; toX: scene.width * 0.45; fromY: scene.height * 0.85; toY: scene.height * 0.15; period: 60000 }
	}

	// ---------- Arabesque ----------
	component Ring: Canvas {
		id: ring
		property int petals: 12
		property real reach: 0.9      // how far a petal's tip is from the middle, 0..1
		property int lines: 14
		property bool odd: false
		property color tint: "#8fd3ff"
		property int period: 90000
		property int dir: 1
		anchors.centerIn: parent
		width: Math.min(scene.width, scene.height) * 1.05; height: width
		onPaint: {
			const c = getContext("2d"), r = width / 2
			c.reset()
			c.translate(r, r)
			c.lineWidth = Math.max(1, width / 1100)
			for (let p = 0; p < petals; p++) {
				c.save()
				c.rotate(p * 2 * Math.PI / petals)
				for (let i = odd ? 1 : 0; i < lines; i += 2) {
					const t = (i + 1) / lines, tip = r * reach * (0.45 + 0.55 * t), wide = r * 0.34 * t
					c.strokeStyle = Qt.rgba(tint.r, tint.g, tint.b, 0.16 + 0.5 * t)
					c.beginPath()
					c.moveTo(0, 0)
					c.bezierCurveTo(wide, -tip * 0.35, wide * 0.7, -tip * 0.85, 0, -tip)
					c.bezierCurveTo(-wide * 0.7, -tip * 0.85, -wide, -tip * 0.35, 0, 0)
					c.stroke()
				}
				c.restore()
			}
		}
		RotationAnimation on rotation { running: scene.moving; loops: Animation.Infinite; from: 0; to: 360 * ring.dir; duration: ring.period; direction: ring.dir > 0 ? RotationAnimation.Clockwise : RotationAnimation.Counterclockwise }
		SequentialAnimation on scale {
			running: scene.moving; loops: Animation.Infinite
			NumberAnimation { from: 0.92; to: 1.06; duration: ring.period / 6; easing.type: Easing.InOutSine }
			NumberAnimation { from: 1.06; to: 0.92; duration: ring.period / 6; easing.type: Easing.InOutSine }
		}
	}
	component Arabesque: Rectangle {
		gradient: Gradient { GradientStop { position: 0; color: "#0b1026" } GradientStop { position: 1; color: "#050610" } }
		clip: true
		Ring { petals: 16; reach: 0.98; tint: "#6aa8ff"; period: 150000; dir: 1 }
		Ring { petals: 16; reach: 0.98; tint: "#b58cff"; period: 150000; dir: -1; odd: true }
		Ring { petals: 10; reach: 0.72; tint: "#7ee8c8"; period: 110000; dir: -1 }
		Ring { petals: 10; reach: 0.72; tint: "#ffd166"; period: 110000; dir: 1; odd: true }
		Ring { petals: 6; reach: 0.42; tint: "#ff8ab8"; period: 80000; dir: 1 }
		Ring { petals: 6; reach: 0.42; tint: "#ffffff"; period: 80000; dir: -1; odd: true }
	}

	// ---------- Clock ----------
	component BigClock: Item {
		property date now: new Date()
		Timer { interval: 1000; repeat: true; running: true; onTriggered: parent.now = new Date() }
		Drift { anchors.fill: parent }
		Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.45) }
		Column {
			anchors.centerIn: parent
			spacing: scene.height * 0.01
			Text {
				anchors.horizontalCenter: parent.horizontalCenter
				text: W.clock(parent.parent.now, Prefs.opt("clock-24h", false) === true)
				color: "#ffffff"
				font { family: Theme.font; pixelSize: scene.height * 0.26; weight: Font.Bold; features: { "tnum": 1 } }
			}
			Text {
				anchors.horizontalCenter: parent.horizontalCenter
				text: Qt.formatDate(parent.parent.now, "dddd, d MMMM")
				color: Qt.rgba(1, 1, 1, 0.82)
				font { family: Theme.font; pixelSize: scene.height * 0.045; weight: Font.DemiBold }
			}
		}
	}

	// A scene with nothing to show: Drift with one line saying why.
	component Notice: Item {
		property string text: ""
		Drift { anchors.fill: parent }
		Text { anchors.centerIn: parent; text: parent.text; color: Qt.rgba(1, 1, 1, 0.85); font { family: Theme.font; pixelSize: 20; weight: Font.DemiBold } }
	}

	// ---------- Photos ----------
	component Slide: Image {
		id: slide
		anchors.fill: parent
		fillMode: Image.PreserveAspectCrop
		sourceSize.width: scene.width; sourceSize.height: scene.height
		asynchronous: true; cache: false
		opacity: 0
		property bool isFront: false
		// The old picture stays opaque underneath while the new one fades in over it.
		onStatusChanged: if (status === Image.Ready && !isFront) { z = 1; other.z = 0; fadeIn.restart(); zoom.restart() }
		property Item other
		property Item gallery
		property int slot: 0
		NumberAnimation { id: fadeIn; target: slide; property: "opacity"; from: 0; to: 1; duration: scene.moving ? 1400 : 0; easing.type: Easing.OutCubic; onFinished: { slide.isFront = true; slide.other.isFront = false; slide.other.opacity = 0; slide.other.source = ""; slide.gallery.front = slide.slot } }
		NumberAnimation { id: zoom; target: slide; property: "scale"; from: 1; to: scene.moving ? 1.08 : 1; duration: 11000 }
	}

	component Photos: Item {
		id: show
		property var files: []
		property int at: -1
		property int front: 0
		property bool listed: false
		Process {
			running: Saver.photoFolder !== ""
			command: ["wacos-wallpaper", "folder", Saver.photoFolder]
			stdout: StdioCollector {
				onStreamFinished: {
					const l = text.split("\n").filter(f => /\.(jpe?g|png|bmp|webp)$/i.test(f))
					for (let i = l.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); const t = l[i]; l[i] = l[j]; l[j] = t }
					show.files = l; show.listed = true
					if (l.length > 0) show.step()
				}
			}
		}
		function step() {
			at = (at + 1) % files.length
			const next = front === 0 ? p1 : p0
			next.source = Paths.url(files[at])
		}
		Timer { interval: 9000; repeat: true; running: show.files.length > 1; onTriggered: show.step() }
		Notice { anchors.fill: parent; visible: show.files.length === 0; text: Saver.photoFolder === "" ? "Choose a photo folder in Settings > Wallpaper > Screen Saver." : show.listed ? "That folder has no pictures." : "" }
		Slide { id: p0; other: p1; gallery: show; slot: 0 }
		Slide { id: p1; other: p0; gallery: show; slot: 1 }
	}

	// ---------- My video, and the wallpaper's clip ----------
	component Clip: Item {
		id: clipView
		property string file: ""
		property string still: ""
		Image { anchors.fill: parent; source: clipView.still; fillMode: Image.PreserveAspectCrop; sourceSize.width: scene.width; sourceSize.height: scene.height; asynchronous: true }
		Loader {
			anchors.fill: parent
			active: clipView.file !== "" && scene.primary
			source: "WallVideo.qml"
			onLoaded: item.source = clipView.file
		}
	}
	component MyVideo: Item {
		id: mine
		property string file: ""
		property bool looked: false
		readonly property bool isFile: /\.(mp4|mov|m4v|mkv|webm|avi)$/i.test(Saver.videoPath)
		Process {
			running: Saver.videoPath !== "" && !mine.isFile
			command: ["wacos-wallpaper", "folder", Saver.videoPath]
			stdout: StdioCollector {
				onStreamFinished: {
					const l = text.split("\n").filter(f => /\.(mp4|mov|m4v|mkv|webm)$/i.test(f))
					mine.looked = true
					if (l.length > 0) mine.file = Paths.url(l[Math.floor(Math.random() * l.length)])
				}
			}
		}
		Component.onCompleted: if (isFile) file = Paths.url(Saver.videoPath)
		Notice { anchors.fill: parent; visible: mine.file === ""; text: Saver.videoPath === "" ? "Choose a video in Settings > Wallpaper > Screen Saver." : mine.looked ? "That folder has no videos." : "" }
		Clip { anchors.fill: parent; visible: mine.file !== ""; file: mine.file }
	}
	component Desk: Item {
		Rectangle { anchors.fill: parent; color: Walls.now.colour }
		Item {
			anchors.fill: parent
			Clip { anchors.fill: parent; still: Walls.still !== "" ? Walls.still : (Walls.now.kind === "colour" ? "" : Walls.fallback); file: Walls.now.kind === "video" ? Walls.now.source : "" }
			// a still picture drifts slowly closer, so the screen never rests on one frame
			NumberAnimation on scale { running: scene.moving && Walls.now.kind === "image"; from: 1; to: 1.07; duration: 60000; easing.type: Easing.InOutSine }
		}
	}

	Loader {
		anchors.fill: parent
		sourceComponent: scene.style === "arabesque" ? arabesque : scene.style === "clock" ? clock : scene.style === "photos" ? photos : scene.style === "video" ? video : scene.style === "wallpaper" ? desk : drift
	}
	Component { id: drift; Drift {} }
	Component { id: arabesque; Arabesque {} }
	Component { id: clock; BigClock {} }
	Component { id: photos; Photos {} }
	Component { id: video; MyVideo {} }
	Component { id: desk; Desk {} }
}
