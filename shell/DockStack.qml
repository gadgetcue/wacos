import "lib/Paths.js" as Paths
import QtQuick
import Quickshell
import Quickshell.Io

// A folder in the Dock, opened as macOS does: a fan of the newest files curving up from the icon, a grid, or a list.
// The measurements are MacDock's (DownloadsFan.cs): 60 point icons, 66 point steps, the fan bending right.
Item {
	id: stack
	readonly property bool on: Shell.panel === "stack"
	property real t: 1
	// Beside a Dock on the left or right there is no room for a fan, so the folder opens as a grid.
	readonly property string side: Shell.stackSide
	readonly property string style: side !== "bottom" ? "grid" : Prefs.opt("stack-style", "fan")
	property var files: []
	readonly property int shown: style === "grid" ? Math.min(files.length, 24) : Math.min(files.length, Math.max(3, Math.min(10, Math.floor((height - base - 90) / 66))))
	readonly property real base: Theme.dockIcon + 34      // the top of the Dock, from the bottom of the screen
	readonly property real originX: Shell.stackX

	function read() {
		lister.running = false
		lister.command = ["sh", "-c", "find \"$1\" -maxdepth 1 -mindepth 1 -not -name '.*' -printf '%T@\\t%y\\t%p\\n' | sort -rn | head -40", "sh", Shell.stackPath]
		lister.running = true
	}
	onOnChanged: if (on) { files = []; read() }
	Connections { target: Shell; function onStackPathChanged() { if (stack.on) { stack.files = []; stack.read() } } }
	Process {
		id: lister
		stdout: StdioCollector {
			onStreamFinished: stack.files = text.split("\n").filter(l => l).map(l => {
				const p = l.split("\t"), path = p.slice(2).join("\t"), name = path.split("/").pop(), ext = name.split(".").pop().toLowerCase()
				const picture = ["png", "jpg", "jpeg", "webp", "gif", "bmp", "svg"].indexOf(ext) >= 0
				const icon = p[1] === "d" ? "folder" : ["mp4", "mkv", "mov", "webm"].indexOf(ext) >= 0 ? "video-x-generic" : ["mp3", "flac", "wav", "m4a", "ogg"].indexOf(ext) >= 0 ? "audio-x-generic"
					: ["zip", "gz", "xz", "7z", "rar", "tar", "dmg"].indexOf(ext) >= 0 ? "package-x-generic" : ext === "pdf" ? "application-pdf" : "text-x-generic"
				return { path: path, name: name, picture: picture, icon: icon }
			})
		}
	}
	function open(path) { Shell.close(); Shell.run(["wacos-open", path]) }
	function openFolder() { const p = Shell.stackPath; Shell.close(); Shell.run(["wacos-app", "files", p]) }

	component Face: Item {
		property var file
		property int size: 60
		AppIcon { anchors.fill: parent; visible: !pic.visible; size: parent.size; icon: parent.file.icon }
		Image { id: pic; anchors.fill: parent; visible: parent.file.picture && status === Image.Ready; source: parent.file.picture ? Paths.url(parent.file.path) : ""; sourceSize: Qt.size(160, 160); fillMode: Image.PreserveAspectFit; asynchronous: true }
	}
	component Tag: Rectangle {
		property alias text: tx.text
		width: Math.min(260, tx.implicitWidth + 18); height: 22; radius: 11
		color: Theme.dark ? Qt.rgba(0.14, 0.14, 0.16, 0.9) : Qt.rgba(0.97, 0.97, 0.98, 0.92)
		Text { id: tx; anchors.centerIn: parent; width: parent.width - 18; elide: Text.ElideMiddle; horizontalAlignment: Text.AlignHCenter; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
	}

	// ---- fan and list ----
	Repeater {
		model: stack.on && stack.style !== "grid" ? stack.shown + 1 : 0
		Item {
			id: it
			required property int index
			readonly property bool more: index === stack.shown       // the button at the top: open the folder
			readonly property var file: more ? null : stack.files[index]
			readonly property real curve: stack.style === "fan" ? 2.5 : 0
			readonly property real cx: stack.originX + Math.pow(index, 1.6) * curve * stack.t
			readonly property real cy: stack.height - stack.base - 36 - index * (stack.style === "list" ? 64 : 66) * stack.t
			x: Math.round(cx - 30); y: Math.round(cy - 30)
			width: 60; height: 60
			opacity: stack.t
			rotation: stack.style === "fan" ? Math.min(18, 1 + 1.9 * index) * 0.6 * stack.t : 0
			scale: ma.containsMouse ? 1.1 : 1
			Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
			Loader { anchors.fill: parent; active: !it.more && !!it.file; sourceComponent: Face { file: it.file } }
			Rectangle {
				visible: it.more
				anchors.centerIn: parent; width: 44; height: 44; radius: 22
				color: Qt.rgba(0.14, 0.14, 0.16, 0.85)
				Ico { anchors.centerIn: parent; name: "folder"; size: 20; color: "#ffffff" }
			}
			Tag { anchors { right: parent.left; rightMargin: 8; verticalCenter: parent.verticalCenter } text: it.more ? "Open in Files" : it.file ? it.file.name : "" }
			MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: it.more ? stack.openFolder() : stack.open(it.file.path) }
		}
	}

	// ---- grid ----
	Glass {
		id: grid
		visible: stack.on && stack.style === "grid"
		strong: true
		radius: 22
		readonly property int cols: Math.max(1, Math.min(5, stack.shown))
		width: Math.max(300, cols * 104 + 28)
		height: Math.min(stack.height - (stack.side === "bottom" ? stack.base + 60 : 80), flow.implicitHeight + 62)
		x: Math.round(stack.side === "left" ? stack.base + 8 : stack.side === "right" ? stack.width - stack.base - width - 8 : Math.max(8, Math.min(stack.width - width - 8, stack.originX - width / 2)))
		y: stack.side === "bottom" ? stack.height - stack.base - height - 8 : Math.round(Math.max(Theme.barHeight + 8, Math.min(stack.height - height - 8, stack.originX - height / 2)))
		opacity: stack.t
		scale: 0.85 + 0.15 * stack.t; transformOrigin: stack.side === "left" ? Item.Left : stack.side === "right" ? Item.Right : Item.Bottom
		MouseArea { anchors.fill: parent }
		Flickable {
			anchors { fill: parent; margins: 14; bottomMargin: 48 }
			clip: true; boundsBehavior: Flickable.StopAtBounds
			contentHeight: flow.implicitHeight
			Flow {
				id: flow
				width: parent.width
				Repeater {
					model: grid.visible ? stack.shown : 0
					Rectangle {
						id: cell
						required property int index
						readonly property var file: stack.files[index]
						width: 104; height: 98; radius: 10
						color: gma.containsMouse ? Theme.fill : "transparent"
						Face { anchors.horizontalCenter: parent.horizontalCenter; y: 6; width: 60; height: 60; file: cell.file }
						Text { x: 6; y: 72; width: parent.width - 12; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideMiddle; text: cell.file.name; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
						MouseArea { id: gma; anchors.fill: parent; hoverEnabled: true; onClicked: stack.open(cell.file.path) }
					}
				}
			}
		}
		Rectangle {
			anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 12 }
			width: ot.implicitWidth + 26; height: 26; radius: 13
			color: om.containsMouse ? Theme.fillStrong : Theme.fill
			Text { id: ot; anchors.centerIn: parent; text: stack.files.length ? "Open in Files" : "This folder is empty"; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
			MouseArea { id: om; anchors.fill: parent; hoverEnabled: true; onClicked: stack.openFolder() }
		}
	}
	readonly property alias gridPanel: grid
}
