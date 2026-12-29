import QtQuick
import Quickshell
import Quickshell.Wayland

// The cards down the left side while Stage Manager is on.
Variants {
	model: Quickshell.screens
	PanelWindow {
		id: strip
		required property var modelData
		screen: modelData
		visible: Stage.on && Prefs.opt("stage-recents", true) !== false && modelData === Quickshell.screens[0]
		anchors { left: true; top: true; bottom: true }
		implicitWidth: 176
		exclusiveZone: 176
		color: "transparent"
		WlrLayershell.layer: WlrLayer.Top
		WlrLayershell.namespace: "wacos-stage"
		mask: Region { item: column }
		readonly property int cardW: 132
		readonly property int cardH: 92
		// The genie effect draws a window into its card, so the Dock tells the compositor where each one is.
		function publish() {
			if (modelData !== Quickshell.screens[0]) return
			const out = []
			for (let i = 0; i < cards.count; i++) {
				const c = cards.itemAt(i)
				if (!c) continue
				const p = c.mapToItem(null, 0, 0), top = strip.screen.height - strip.height
				for (const w of c.modelData.windows) out.push({ id: w.id, x: p.x, y: top + p.y, width: strip.cardW, height: strip.cardH })
			}
			Stage.targets = out
		}
		Timer { id: later; interval: 120; onTriggered: strip.publish() }
		Column {
			id: column
			x: 18
			anchors.verticalCenter: parent.verticalCenter
			spacing: 18
			onHeightChanged: later.restart()
			Repeater {
				id: cards
				model: Stage.groups
				Item {
					id: card
					required property var modelData
					width: strip.cardW; height: strip.cardH
					scale: ma.pressed ? 0.95 : ma.containsMouse ? 1.07 : 1
					Behavior on scale { NumberAnimation { duration: Theme.motion ? 180 : 0; easing.type: Easing.OutCubic } }
					// Cards lean towards the stage, as on the Mac.
					transform: Rotation { origin.x: 0; origin.y: strip.cardH / 2; axis { x: 0; y: 1; z: 0 } angle: ma.containsMouse ? 0 : 18 }
					opacity: 0
					Component.onCompleted: { opacity = 1; later.restart() }
					Behavior on opacity { NumberAnimation { duration: Theme.motion ? 260 : 0 } }
					// Further windows of the same app show as edges behind the first.
					Rectangle { visible: card.modelData.windows.length > 1; anchors { fill: parent; leftMargin: 8; topMargin: -6; rightMargin: -6; bottomMargin: 8 } radius: 8; color: Theme.fillStrong }
					Rectangle { anchors.fill: parent; radius: 8; visible: !shot.ready; color: Theme.dark ? Qt.rgba(0.18, 0.18, 0.2, 0.92) : Qt.rgba(0.95, 0.95, 0.96, 0.92) }
					WinShot { id: shot; anchors.fill: parent; winId: card.modelData.windows[0].id }
					AppIcon { x: -8; y: parent.height - 26; size: 34; icon: card.modelData.entry ? card.modelData.entry.icon : (card.modelData.windows[0].icon || "") }
					MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: Stage.bring(card.modelData) }
				}
			}
		}
	}
}
