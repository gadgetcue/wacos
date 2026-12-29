import QtQuick
import "settings"

// One row of a sidebar, drawn as in Settings: a coloured icon tile and a name, the chosen one in the accent
// colour. The row is as wide as the whole sidebar. Children are laid over it (a name being typed, a second button).
Item {
	id: row
	property string label
	property string sub               // a second, smaller line
	property string note              // at the right: a count, a temperature
	property string icon: "folder"
	property color tint: "#8e8e93"
	property string image             // a picture in place of the icon, e.g. a site's own
	property var dot: null            // a colour: a small dot in place of the icon (a tag)
	property var ring: null           // a colour: a tick circle in place of the icon (a calendar), filled when checked
	property bool checked: true
	property bool selected: false
	property bool aim: false          // something dragged is over this row
	property int depth: 0             // nesting under the row above
	property real meter: -1           // 0 to 1: how full it is
	readonly property bool hovered: ma.containsMouse
	signal clicked(var mouse)
	default property alias extra: over.data

	readonly property int iconSize: Prefs.opt("side-icon", 22)
	readonly property int pad: SetUi.golden ? 10 : 16
	readonly property real textX: pad + 8 + depth * 16 + iconSize + 9
	readonly property color ink: selected ? Theme.accentText : SetUi.text
	readonly property color faint: selected ? Theme.accentText : SetUi.dim
	width: parent ? parent.width : 0
	height: SetUi.sideRow + iconSize - 22 + (sub !== "" ? 12 : 0) + (meter >= 0 ? 6 : 0)

	Rectangle {
		x: row.pad; y: 1; width: parent.width - 2 * row.pad; height: parent.height - 2; radius: 9
		color: row.selected ? Theme.accent : SetUi.hover
		visible: row.selected || row.aim || ma.containsMouse
		border { width: row.aim && !row.selected ? 1.5 : 0; color: Theme.accent }
	}
	Item {
		id: lead
		x: row.pad + 8 + row.depth * 16; width: row.iconSize; height: row.iconSize
		anchors.verticalCenter: parent.verticalCenter
		SetTile { visible: row.dot === null && row.ring === null && !pic.visible; size: row.iconSize; icon: row.icon; tint: row.tint }
		Image { id: pic; anchors.centerIn: parent; width: 18; height: 18; sourceSize: Qt.size(36, 36); source: row.image; visible: status === Image.Ready; asynchronous: true }
		Rectangle { visible: row.dot !== null; anchors.centerIn: parent; width: 12; height: 12; radius: 6; color: row.dot || "transparent"; border { width: row.selected ? 1 : 0; color: "#ffffff" } }
		Rectangle {
			visible: row.ring !== null; anchors.centerIn: parent; width: 18; height: 18; radius: 9
			color: row.checked ? (row.ring || "transparent") : "transparent"
			border { width: 1.5; color: row.ring || "transparent" }
			Ico { visible: row.checked; anchors.centerIn: parent; name: "check"; size: 11; stroke: 2.4; color: "#ffffff" }
		}
	}
	Column {
		x: row.textX; width: row.width - x - row.pad - 8 - (noteText.text !== "" ? noteText.width + 6 : 0)
		anchors.verticalCenter: parent.verticalCenter
		spacing: 1
		Text { width: parent.width; elide: Text.ElideRight; text: row.label; color: row.ink; font { family: Theme.font; pixelSize: 14; weight: Font.Bold } }
		Text { visible: row.sub !== ""; width: parent.width; elide: Text.ElideRight; text: row.sub; color: row.faint; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
		Item {
			visible: row.meter >= 0; width: parent.width; height: 6
			Rectangle { y: 3; width: parent.width; height: 3; radius: 1.5; color: row.selected ? Qt.rgba(1, 1, 1, 0.35) : Theme.fillStrong }
			Rectangle { y: 3; width: parent.width * Math.max(0, Math.min(1, row.meter)); height: 3; radius: 1.5; color: row.selected ? "#ffffff" : Theme.accent }
		}
	}
	Text { id: noteText; anchors { right: parent.right; rightMargin: row.pad + 8; verticalCenter: parent.verticalCenter } text: row.note; color: row.faint; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
	MouseArea {
		id: ma
		anchors.fill: parent; hoverEnabled: true
		acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
		onClicked: e => row.clicked(e)
	}
	Item { id: over; anchors.fill: parent }
}
