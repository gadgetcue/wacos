import "lib/Paths.js" as Paths
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// The floating thumbnail after a capture or recording: a small picture that slides in at the right
// and leaves after five seconds. A click opens it, a drag to the right dismisses it, a drag any other
// way carries the file, and resting the pointer on it shows what else can be done.
PanelWindow {
	id: th
	readonly property string file: Quickshell.env("WACOS_CAPTURE_FILE") || ""
	readonly property bool video: file.endsWith(".mp4")
	property string poster: video ? "" : file
	property real shift: 1          // 1 = off screen to the right, 0 = in place
	property real pulled: 0
	property bool armed: false      // Delete asks once more
	property bool leaving: false

	anchors { bottom: true; right: true }
	margins { bottom: 90; right: 16 }
	exclusionMode: ExclusionMode.Ignore
	implicitWidth: 260; implicitHeight: 176
	color: "transparent"
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "wacos-thumbnail"

	function leave() { if (leaving) return; leaving = true; slide.to = 1; slide.restart(); bye.start() }
	function open() {
		if (video) Quickshell.execDetached(["xdg-open", file])
		else Quickshell.execDetached(["sh", "-c", "[ -f \"${WACOS_SHELL_DIR:-/usr/share/wacos/shell}/app-preview.qml\" ] && exec wacos-app preview \"$0\"; exec xdg-open \"$0\"", file])
		leave()
	}
	NumberAnimation { id: slide; target: th; property: "shift"; to: 0; duration: Theme.motion ? 280 : 0; easing.type: Easing.OutCubic }
	Timer { id: bye; interval: Theme.motion ? 300 : 0; onTriggered: Qt.quit() }
	Timer { interval: 5000; running: !over.hovered && !th.leaving && th.poster !== ""; onTriggered: th.leave() }
	Component.onCompleted: { slide.start(); if (video) still.running = true }
	Process {
		id: still
		readonly property string out: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/wacos-poster.jpg"
		command: ["wacos-capture", "frame", th.file, out, "0", "360"]
		onExited: code => th.poster = code === 0 ? out : th.file
	}

	Rectangle {
		id: card
		x: 8 + th.shift * 270 + th.pulled; y: 8
		width: 244; height: 160; radius: 12
		color: Theme.dark ? Qt.rgba(0.14, 0.145, 0.17, 0.95) : Qt.rgba(0.96, 0.965, 0.975, 0.95)
		border { width: 1; color: Theme.line }
		HoverHandler { id: over; onHoveredChanged: if (!hovered) th.armed = false }
		Image {
			id: pic
			anchors { fill: parent; margins: 5 }
			source: th.poster ? Paths.url(th.poster) : ""
			sourceSize.width: 488
			fillMode: Image.PreserveAspectFit
			asynchronous: true
		}
		Rectangle {
			visible: th.video && !over.hovered
			anchors { left: parent.left; bottom: parent.bottom; margins: 10 }
			width: 46; height: 18; radius: 9; color: Qt.rgba(0, 0, 0, 0.6)
			Text { anchors.centerIn: parent; text: "Video"; color: "#ffffff"; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
		}
		Item {
			id: carry
			Drag.dragType: Drag.Automatic
			Drag.supportedActions: Qt.CopyAction
			Drag.mimeData: ({ "text/uri-list": Paths.url(th.file) })
			Drag.onDragFinished: th.leave()
		}
		MouseArea {
			anchors.fill: parent
			preventStealing: true
			property point from
			property bool moved: false
			onPressed: e => { from = mapToItem(null, e.x, e.y); moved = false }
			onPositionChanged: e => {
				const p = mapToItem(null, e.x, e.y), dx = p.x - from.x, dy = p.y - from.y
				if (Math.abs(dx) + Math.abs(dy) > 6) moved = true
				if (dx > 0 && dx > Math.abs(dy)) th.pulled = dx
				else if (moved && th.pulled === 0 && !carry.Drag.active) carry.Drag.active = true
			}
			onReleased: { if (th.pulled > 60) th.leave(); else { th.pulled = 0; if (!moved) th.open() } }
		}
		Row {
			visible: over.hovered
			anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 10 }
			spacing: 6
			Repeater {
				model: [
					{ text: "Folder", run: () => { Quickshell.execDetached(["wacos-app", "files", th.file.slice(0, th.file.lastIndexOf("/"))]); th.leave() } },
					{ text: "Copy", run: () => { Quickshell.execDetached(th.video ? ["wl-copy", "--type", "text/uri-list", Paths.url(th.file)] : ["sh", "-c", "wl-copy --type image/png < \"$0\"", th.file]); th.leave() } },
					{ text: th.video ? "Trim" : "Edit", run: () => { if (th.video) { Quickshell.execDetached(["env", "WACOS_CAPTURE=trim", "WACOS_CAPTURE_FILE=" + th.file, "qs", "-p", Quickshell.shellDir + "/app-capture.qml"]); th.leave() } else th.open() } },
					{ text: th.armed ? "Confirm" : "Delete", run: () => { if (!th.armed) { th.armed = true; return } Quickshell.execDetached(["wacos-capture", "trash", th.file]); th.leave() } }
				]
				Rectangle {
					id: pill
					required property var modelData
					width: t.implicitWidth + 18; height: 26; radius: 13
					color: Qt.rgba(0, 0, 0, pm.containsMouse ? 0.82 : 0.62)
					border { width: 1; color: Qt.rgba(1, 1, 1, 0.22) }
					Text { id: t; anchors.centerIn: parent; text: pill.modelData.text; color: "#ffffff"; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
					MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: pill.modelData.run() }
				}
			}
		}
	}
}
