import QtQuick

// Switch: the knob slides and the track takes the accent colour.
Rectangle {
	id: root
	property bool on: false
	signal toggled(bool on)
	implicitWidth: 38; implicitHeight: 22; radius: 11
	color: on ? "#34c759" : Theme.fillStrong
	Behavior on color { ColorAnimation { duration: Theme.normal } }
	Rectangle {
		x: root.on ? root.width - width - 2 : 2; y: 2
		width: ma.pressed ? 22 : 18; height: 18; radius: 9; color: "#ffffff"
		Behavior on x { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
		Behavior on width { NumberAnimation { duration: Theme.fast } }
	}
	MouseArea { id: ma; anchors { fill: parent; margins: -4 } onClicked: { root.on = !root.on; root.toggled(root.on) } }
}
