import QtQuick
import Quickshell
import Quickshell.Wayland

// The Dock: pinned and running apps on a glass shelf, with magnification under the pointer.
Variants {
	model: Quickshell.screens
	PanelWindow {
		id: win
		required property var modelData
		screen: modelData
		anchors { bottom: true; left: true; right: true }
		readonly property int icon: Theme.dockIcon
		readonly property real maxScale: Prefs.magnify ? Number(Prefs.opt("dock-mag", 1.6)) : 1.0
		visible: Prefs.opt("dock-show", true) !== false
		readonly property bool autoHide: Prefs.opt("dock-autohide", false) === true
		// With auto-hide the Dock slides below the screen edge and comes back when the pointer reaches the edge.
		property bool revealed: false
		readonly property bool wanted: hovering || edge.containsMouse
		onWantedChanged: { if (wanted) { leave.stop(); revealed = true } else leave.restart() }
		Timer { id: leave; interval: 450; onTriggered: win.revealed = false }
		readonly property bool tucked: autoHide && !revealed
		property real drop: tucked ? icon + 30 : 0
		Behavior on drop { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
		implicitHeight: Math.round(icon * maxScale) + 44
		exclusiveZone: autoHide ? 0 : icon + 22
		color: "transparent"
		WlrLayershell.layer: WlrLayer.Top
		WlrLayershell.namespace: "wacos-dock"
		BackgroundEffect.blurRegion: Region { item: win.drop > win.icon ? null : shelf; radius: shelf.radius }
		mask: Region { item: hit; Region { item: edge } }
		MouseArea { id: edge; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 3; hoverEnabled: true; acceptedButtons: Qt.NoButton }

		property real pointerX: -1
		property bool hovering: false

		// Input area: the shelf plus the room icons grow into.
		Item {
			id: hit
			z: 1
			anchors.horizontalCenter: parent.horizontalCenter
			anchors.bottom: parent.bottom
			anchors.bottomMargin: -win.drop
			width: shelf.width + 40
			height: win.hovering ? parent.height : win.icon + 22
			HoverHandler {
				id: hover
				onPointChanged: win.pointerX = hit.mapToItem(row, point.position.x, 0).x
				onHoveredChanged: { win.hovering = hovered; if (!hovered) win.pointerX = -1 }
			}
		}

		Glass {
			id: shelf
			anchors.horizontalCenter: parent.horizontalCenter
			anchors.bottom: parent.bottom
			anchors.bottomMargin: 6 - win.drop
			height: win.icon + 14
			width: row.width + 16
			radius: Math.min(height / 2, Number(Prefs.opt("dock-radius", 24)))
			Behavior on width { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
		}

		Row {
			id: row
			parent: hit
			anchors.horizontalCenter: parent.horizontalCenter
			anchors.bottom: parent.bottom
			anchors.bottomMargin: 13
			spacing: 0

			DockItem { special: "launchpad"; label: "Applications"; visible: Prefs.opt("dock-launchpad", true) !== false }
			Repeater {
				model: Shell.dockApps
				DockItem { required property var modelData; app: modelData }
			}
			Item {
				visible: Prefs.opt("dock-trash", true) !== false
				width: 17; height: win.icon
				anchors.bottom: parent.bottom
				Rectangle { anchors.centerIn: parent; width: 1; height: win.icon - 12; color: Theme.line }
			}
			DockItem { special: "trash"; label: "Trash"; visible: Prefs.opt("dock-trash", true) !== false }
		}

		component DockItem: Item {
			id: it
			property var app: null
			property string special: ""
			property string label: app ? (app.entry ? app.entry.name : Shell.prettify(app.appId || "App")) : ""
			readonly property bool running: app && app.windows.length > 0
			readonly property real centre: x + width / 2
			// Cosine falloff over about three icon widths.
			readonly property real mag: {
				if (win.pointerX < 0) return 1
				const d = Math.abs(win.pointerX - centre)
				const reach = win.icon * 2.6
				if (d >= reach) return 1
				return 1 + (win.maxScale - 1) * (0.5 + 0.5 * Math.cos(Math.PI * d / reach))
			}
			property real scaleNow: mag
			Behavior on scaleNow { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
			width: Math.round(win.icon * scaleNow) + 8
			height: Math.round(win.icon * scaleNow)
			anchors.bottom: parent.bottom

			property real bounce: 0
			SequentialAnimation {
				id: bounceAnim
				NumberAnimation { target: it; property: "bounce"; to: -18; duration: 180; easing.type: Easing.OutQuad }
				NumberAnimation { target: it; property: "bounce"; to: 0; duration: 220; easing.type: Easing.OutBounce }
			}

			Item {
				id: face
				width: parent.height; height: parent.height
				anchors.horizontalCenter: parent.horizontalCenter
				y: it.bounce
				scale: ma.pressed ? 0.88 : 1
				Behavior on scale { NumberAnimation { duration: ma.pressed ? 90 : 260; easing.type: Easing.OutCubic } }
				AppIcon {
					anchors.fill: parent
					size: parent.width
					icon: it.special === "launchpad" ? "wacos-apps" : it.special === "trash" ? "wacos-trash"
						: it.app ? (it.app.entry ? it.app.entry.icon : (it.app.icon || "")) : ""
				}
			}

			Rectangle {
				visible: it.running && Prefs.opt("dock-dots", true) !== false
				anchors.horizontalCenter: parent.horizontalCenter
				anchors.top: parent.bottom
				anchors.topMargin: 2
				width: 4; height: 4; radius: 2
				color: Theme.text
				opacity: 0.85
			}

			// Name label above the icon.
			Rectangle {
				visible: win.hovering && ma.containsMouse && it.label.length > 0
				anchors.horizontalCenter: parent.horizontalCenter
				anchors.bottom: face.top
				anchors.bottomMargin: 8
				width: tip.implicitWidth + 20; height: 26; radius: 13
				color: Theme.glassStrong
				border.width: 1; border.color: Theme.rim
				Text { id: tip; anchors.centerIn: parent; text: it.label; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Medium } }
			}

			MouseArea {
				id: ma
				anchors.fill: parent
				hoverEnabled: true
				acceptedButtons: Qt.LeftButton | Qt.MiddleButton
				onClicked: e => {
					if (it.special === "launchpad") { Shell.toggle("launchpad"); return }
					if (it.special === "trash") { Shell.run(["wacos-app", "files", Quickshell.env("HOME") + "/.local/share/Trash/files"]); return }
					if (e.button === Qt.MiddleButton || !it.running) {
						if (Theme.motion && Prefs.opt("dock-bounce", true) !== false) bounceAnim.restart()
						if (it.app.entry) it.app.entry.execute()
					} else Shell.activateApp(it.app)
				}
			}
		}
	}
}
