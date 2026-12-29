import QtQuick
import Quickshell
import Quickshell.Wayland

// A card dragged out of the Island: it stays on the desktop where it was dropped until it is closed.
Variants {
	model: Prefs.showIsland && Isle.on("island-pinout") ? Isle.pinned.map(p => p.id) : []
	PanelWindow {
		id: win
		required property string modelData
		readonly property var at: Isle.pinned.find(p => p.id === modelData) || ({ x: 40, y: 60 })
		property real dx: 0
		property real dy: 0
		visible: !Shell.locked
		anchors { top: true; left: true }
		margins { left: Math.round(at.x + dx); top: Math.round(at.y + dy) }
		implicitWidth: 428
		implicitHeight: Math.max(60, card.height + 36)
		exclusionMode: ExclusionMode.Ignore
		color: "transparent"
		WlrLayershell.layer: WlrLayer.Bottom
		WlrLayershell.namespace: "wacos-island-pinned"
		Rectangle {
			anchors.fill: parent; radius: 36; color: Qt.rgba(0, 0, 0, 0.82)
			Item {
				width: parent.width; height: 26
				MouseArea {
					anchors.fill: parent; cursorShape: Qt.SizeAllCursor
					property point from
					onPressed: m => from = Qt.point(m.x, m.y)
					// the window follows the pointer: move by how far it strayed from where it was taken
					onPositionChanged: m => { win.dx += m.x - from.x; win.dy += m.y - from.y }
					onReleased: { Isle.movePinned(win.modelData, win.margins.left, win.margins.top); win.dx = 0; win.dy = 0 }
				}
				Rectangle { anchors.centerIn: parent; width: 36; height: 4; radius: 2; color: Qt.rgba(1, 1, 1, 0.3) }
				IslandButton { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } size: 20; quiet: true; icon: "x"; onClicked: Isle.unpin(win.modelData) }
			}
			IslandCard { id: card; x: 10; y: 26; w: 408; cid: win.modelData }
		}
	}
}
