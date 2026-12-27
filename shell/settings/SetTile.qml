import QtQuick
import ".."

// The coloured icon of a Settings page. Light: a white symbol on a coloured tile. Dark, macOS 27 look: a near-black
// tile with the symbol itself in colour.
Item {
	id: tile
	property string icon: ""
	property color tint: "#8e8e93"
	property real size: 22
	implicitWidth: size; implicitHeight: size
	width: size; height: size
	readonly property bool night: SetUi.dark && SetUi.golden
	readonly property bool plain: tint.hsvSaturation < 0.12
	readonly property color ink: !night ? "#ffffff" : plain ? "#cdcdd2" : Qt.colorEqual(tint, "#5856d6") ? "#7a78ff" : tint
	Rectangle {
		anchors.fill: parent
		radius: tile.size * 0.27
		gradient: Gradient {
			GradientStop { position: 0; color: tile.night ? "#19181b" : Qt.lighter(tile.tint, 1.12) }
			GradientStop { position: 1; color: tile.night ? "#131215" : tile.tint }
		}
		border { width: tile.night ? 1 : 0; color: Qt.rgba(1, 1, 1, 0.086) }
	}
	Ico { anchors.centerIn: parent; name: tile.icon; size: tile.size * 0.74; stroke: 1.8; color: tile.ink }
}
