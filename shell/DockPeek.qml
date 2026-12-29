import QtQuick
import Quickshell
import Quickshell.Wayland

// MacDock's window previews: resting on a running app's icon shows a card with a picture of each of its windows.
// Click one to bring it forward; the cross closes it.
PanelWindow {
	id: peek
	property var item: null          // the Dock item being pointed at
	property real anchorX: 0
	property real dockHeight: 100
	readonly property alias hovered: over.hovered
	signal done()

	readonly property var wins: item && item.app ? item.app.windows.slice(0, 6) : []
	readonly property int tileW: Math.min(240, Math.floor((width - 40) / Math.max(1, wins.length)) - 8)
	readonly property int shotH: Math.round(tileW * 0.6)

	visible: wins.length > 0 && Shell.panel === ""
	onVisibleChanged: if (visible) grab()
	onWinsChanged: if (visible) grab()
	// A minimised window keeps the picture taken while it was on screen.
	function grab() { Thumbs.take(wins.filter(w => !w.minimized).map(w => w.id)) }

	anchors { bottom: true; left: true; right: true }
	margins.bottom: dockHeight
	exclusionMode: ExclusionMode.Ignore
	implicitHeight: shotH + 50
	color: "transparent"
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "wacos-peek"
	mask: Region { item: card }
	BackgroundEffect.blurRegion: Region { item: card; radius: card.radius }

	Glass {
		id: card
		strong: true
		radius: 16
		width: row.width + 12
		height: peek.shotH + 46
		x: Math.round(Math.max(8, Math.min(peek.width - width - 8, peek.anchorX - width / 2)))
		anchors.bottom: parent.bottom
		HoverHandler { id: over }
		Row {
			id: row
			x: 6; y: 6
			spacing: 8
			Repeater {
				model: peek.wins
				Rectangle {
					id: tile
					required property var modelData
					width: peek.tileW; height: peek.shotH + 34; radius: 11
					color: ma.containsMouse || x_.containsMouse ? Theme.fill : "transparent"
					Text { x: 30; y: 7; width: parent.width - 40; elide: Text.ElideRight; text: tile.modelData.title || (peek.item ? peek.item.label : ""); color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
					Rectangle { id: stand; x: 6; y: 28; width: parent.width - 12; height: peek.shotH; radius: 8; color: shot.ready ? "transparent" : Theme.fill }
					WinShot { id: shot; anchors.fill: stand; winId: tile.modelData.id }
					AppIcon { visible: !shot.ready; anchors.centerIn: stand; size: 40; icon: peek.item && peek.item.app && peek.item.app.entry ? peek.item.app.entry.icon : "" }
					MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: { Shell.wm("activate " + tile.modelData.id); peek.done() } }
					Rectangle {
						x: 8; y: 6; width: 17; height: 17; radius: 9
						visible: ma.containsMouse || x_.containsMouse
						color: x_.containsMouse ? "#ff5f57" : Theme.fillStrong
						Ico { anchors.centerIn: parent; name: "x"; size: 9; stroke: 2.6; color: x_.containsMouse ? "#4c0002" : Theme.text }
						MouseArea { id: x_; anchors.fill: parent; hoverEnabled: true; onClicked: Shell.wm("close " + tile.modelData.id) }
					}
				}
			}
		}
	}
}
