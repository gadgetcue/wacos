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
		readonly property real maxScale: 1.6
		implicitHeight: Math.round(icon * maxScale) + 44
		exclusiveZone: icon + 22
		color: "transparent"
		WlrLayershell.layer: WlrLayer.Top
		WlrLayershell.namespace: "wacos-dock"
		BackgroundEffect.blurRegion: Region { item: shelf; radius: shelf.radius }
		mask: Region { item: hit }

		property real pointerX: -1
		property bool hovering: false

		// Input area: the shelf plus the room icons grow into.
		Item {
			id: hit
			anchors.horizontalCenter: parent.horizontalCenter
			anchors.bottom: parent.bottom
			width: shelf.width + 40
			height: win.hovering ? parent.height : win.icon + 22
		}

		Glass {
			id: shelf
			anchors.horizontalCenter: parent.horizontalCenter
			anchors.bottom: parent.bottom
			anchors.bottomMargin: 6
			height: win.icon + 14
			width: row.width + 16
			radius: 24
			Behavior on width { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
		}

		MouseArea {
			id: tracker
			anchors.fill: hit
			hoverEnabled: true
			acceptedButtons: Qt.NoButton
			onPositionChanged: e => { win.pointerX = mapToItem(row, e.x, e.y).x }
			onEntered: win.hovering = true
			onExited: { win.hovering = false; win.pointerX = -1 }
		}

		Row {
			id: row
			anchors.horizontalCenter: parent.horizontalCenter
			anchors.bottom: parent.bottom
			anchors.bottomMargin: 13
			spacing: 0

			DockItem { special: "launchpad"; label: "Applications" }
			Repeater {
				model: Shell.dockApps
				DockItem { required property var modelData; app: modelData }
			}
			Item {
				width: 17; height: win.icon
				anchors.bottom: parent.bottom
				Rectangle { anchors.centerIn: parent; width: 1; height: win.icon - 12; color: Theme.line }
			}
			DockItem { special: "trash"; label: "Trash" }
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
				AppIcon {
					visible: !it.special
					anchors.fill: parent
					size: parent.width
					icon: it.app ? (it.app.entry ? it.app.entry.icon : (it.app.icon || "")) : ""
				}
				// Built-in tiles for Applications and Trash.
				Rectangle {
					visible: !!it.special
					anchors { fill: parent; margins: parent.width * 0.06 }
					radius: width * 0.235
					gradient: Gradient {
						GradientStop { position: 0; color: it.special === "trash" ? "#8c93a3" : "#4aa3ff" }
						GradientStop { position: 1; color: it.special === "trash" ? "#565c6b" : "#1764e8" }
					}
					border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.28)
					Ico { anchors.centerIn: parent; name: it.special === "trash" ? "trash" : "apps"; color: "#ffffff"; size: parent.width * 0.56; stroke: 1.6 }
				}
			}

			Rectangle {
				visible: it.running
				anchors.horizontalCenter: parent.horizontalCenter
				anchors.top: parent.bottom
				anchors.topMargin: 2
				width: 4; height: 4; radius: 2
				color: Theme.text
				opacity: 0.85
			}

			// Name label above the icon.
			Rectangle {
				visible: ma.containsMouse && it.label.length > 0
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
				onPositionChanged: e => { win.pointerX = mapToItem(row, e.x, e.y).x; win.hovering = true }
				onClicked: e => {
					if (it.special === "launchpad") { Shell.toggle("launchpad"); return }
					if (it.special === "trash") { Shell.run(["dolphin", "trash:/"]); return }
					if (e.button === Qt.MiddleButton || !it.running) {
						bounceAnim.restart()
						if (it.app.entry) it.app.entry.execute()
					} else Shell.activateApp(it.app)
				}
			}
		}
	}
}
