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
	property string side: "bottom"
	readonly property bool vert: side !== "bottom"
	readonly property alias hovered: over.hovered
	signal done()

	readonly property var wins: item && item.app ? item.app.windows.slice(0, 6) : []
	readonly property int tileW: vert ? Math.min(200, Math.floor((screen.height - 120) / Math.max(1, wins.length) * 1.3)) : Math.min(240, Math.floor((width - 40) / Math.max(1, wins.length)) - 8)
	readonly property int shotH: Math.round(tileW * 0.6)

	visible: wins.length > 0 && Shell.panel === ""
	onVisibleChanged: if (visible) grab()
	onWinsChanged: if (visible) grab()
	// A minimised window keeps the picture taken while it was on screen.
	function grab() { Thumbs.take(wins.filter(w => !w.minimized).map(w => w.id)) }

	anchors { bottom: true; left: peek.side !== "right"; right: peek.side !== "left"; top: peek.vert }
	margins { bottom: peek.vert ? 0 : peek.dockHeight; left: peek.side === "left" ? peek.dockHeight : 0; right: peek.side === "right" ? peek.dockHeight : 0 }
	exclusionMode: ExclusionMode.Ignore
	implicitHeight: shotH + 50
	implicitWidth: vert ? tileW + 16 : 100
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
		height: row.height + 12
		x: peek.vert ? (peek.width - width) / 2 : Math.round(Math.max(8, Math.min(peek.width - width - 8, peek.anchorX - width / 2)))
		// anchorX is measured along the Dock, in the Dock's own window, which covers the same height as this one.
		y: peek.vert ? Math.round(Math.max(8, Math.min(peek.height - height - 8, peek.anchorX - height / 2))) : peek.height - height
		HoverHandler { id: over }
		Grid {
			id: row
			x: 6; y: 6
			columns: peek.vert ? 1 : 6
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
