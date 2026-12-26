import QtQuick
import ".."

// A click area over part of a widget, with the soft light and small press of MacDock's PressFx.
Item {
	id: hit
	property real radius: Math.min(12, Math.min(width, height) / 2)
	property bool quiet: false       // no light: the thing under it shows the press itself
	readonly property bool pressed: ma.pressed
	readonly property bool hovered: ma.containsMouse
	signal clicked()
	Rectangle {
		anchors.fill: parent; radius: hit.radius; color: "#ffffff"
		opacity: hit.quiet ? 0 : ma.pressed ? 0.14 : ma.containsMouse ? 0.07 : 0
		Behavior on opacity { NumberAnimation { duration: 120 } }
	}
	MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: hit.clicked() }
}
