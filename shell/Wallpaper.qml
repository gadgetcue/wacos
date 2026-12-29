import QtQuick
import Quickshell
import Quickshell.Wayland

// The desktop picture, one per screen, below everything else. A change fades from the old picture to the new one;
// the old one is let go as soon as the fade ends, so only one picture is kept in memory.
Variants {
	model: Quickshell.screens
	PanelWindow {
		id: win
		required property var modelData
		screen: modelData
		anchors { top: true; bottom: true; left: true; right: true }
		exclusionMode: ExclusionMode.Ignore
		WlrLayershell.layer: WlrLayer.Background
		WlrLayershell.namespace: "wacos-wallpaper"
		color: "#0e1c40"
		// A clip plays on the first screen only; the others show its first frame.
		readonly property bool first: Quickshell.screens.length === 0 || Quickshell.screens[0] === modelData

		// One picture, colour or clip, drawn the way "wallpaper-fill" says.
		component Layer: Item {
			id: layer
			property var desc: null
			readonly property bool ready: desc !== null && (desc.kind === "colour" || img.status === Image.Ready || img.status === Image.Error)
			anchors.fill: parent
			opacity: 0
			visible: opacity > 0
			Rectangle { anchors.fill: parent; color: layer.desc ? layer.desc.colour : "transparent" }
			Image {
				id: img
				readonly property string fit: Walls.fill
				property bool missing: false
				source: !layer.desc || layer.desc.kind === "colour" ? "" : (missing ? Walls.fallback : (layer.desc.kind === "video" ? layer.desc.still : layer.desc.source))
				onStatusChanged: if (status === Image.Error && !missing) missing = true   // not downloaded any more: the built-in picture
				anchors.fill: fit === "centre" ? undefined : parent
				anchors.centerIn: fit === "centre" ? parent : undefined
				fillMode: fit === "fit" ? Image.PreserveAspectFit : fit === "stretch" ? Image.Stretch : fit === "tile" ? Image.Tile : fit === "centre" ? Image.Pad : Image.PreserveAspectCrop
				sourceSize.width: fit === "centre" || fit === "tile" ? 0 : win.width
				sourceSize.height: fit === "centre" || fit === "tile" ? 0 : win.height
				asynchronous: true
				cache: false
			}
			Loader {
				anchors.fill: parent
				active: layer.desc !== null && layer.desc.kind === "video" && win.first
				source: "WallVideo.qml"
				onLoaded: { item.source = Qt.binding(() => layer.desc ? layer.desc.source : ""); item.paused = Qt.binding(() => Walls.paused || layer.opacity < 1) }
			}
		}

		Item {
			id: stage
			anchors.fill: parent
			property int front: 0                // which of the two layers is the one on show
			property var pending: null         // the newest wanted picture while a fade runs
			readonly property var layers: [a, b]
			function key(d) { return d ? d.kind + "|" + d.source + "|" + d.colour : "" }
			function show(d) {
				if (fade.running || waiting.target !== null) { pending = d; return }
				const cur = layers[front], other = layers[1 - front]
				if (key(cur.desc) === key(d)) return
				if (cur.desc === null) { cur.desc = d; cur.opacity = 1; return }   // the first picture appears at once
				other.desc = d
				other.z = 1; cur.z = 0
				waiting.target = other
				if (other.ready) waiting.go()
			}
			// The new picture is decoded off screen first, so the fade never starts on an empty layer.
			QtObject {
				id: waiting
				property Item target: null
				readonly property bool ready: target !== null && target.ready
				onReadyChanged: if (ready) Qt.callLater(go)
				function go() { if (target === null) return; fade.target = target; target = null; fade.restart() }
			}
			NumberAnimation {
				id: fade
				property: "opacity"; from: 0; to: 1
				duration: Theme.motion ? 700 : 0
				easing.type: Easing.OutCubic
				onFinished: {
					const old = stage.layers[stage.front]
					stage.front = 1 - stage.front
					old.opacity = 0; old.desc = null
					if (stage.pending) { const p = stage.pending; stage.pending = null; stage.show(p) }
				}
			}
			Layer { id: a }
			Layer { id: b }
			Connections { target: Walls; function onNowChanged() { stage.show(Walls.now) } }
			Component.onCompleted: show(Walls.now)
		}

		MouseArea {
			anchors.fill: parent
			acceptedButtons: Qt.LeftButton | Qt.RightButton
			onClicked: e => {
				// A click on the bare wallpaper puts the windows aside, as Settings > Desktop & Dock says.
				if (e.button === Qt.LeftButton) {
					const when = Prefs.opt("reveal-desktop", "stage")
					if (when === "always" || (when === "stage" && Stage.on)) Shell.cornerAction("desktop")
					return
				}
				if (Prefs.opt("desk-menu", true) !== false) Shell.openMenu(e.x, [
				{ text: "Change Wallpaper…", action: () => Shell.openSettings("wallpaper") },
				{ text: "Next Wallpaper", action: () => { if (!Walls.scanned) Walls.scan(); Walls.next() } },
				{ text: "Edit Widgets…", action: () => Shell.run(["qs", "-p", Quickshell.shellDir, "ipc", "call", "widgets", "gallery"]) }
				])
			}
		}
	}
}
