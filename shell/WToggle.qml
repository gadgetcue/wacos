import QtQuick

// An on/off switch.
Rectangle {
	id: sw
	property bool on: false
	signal toggled(bool on)
	width: 38; height: 22; radius: 11
	color: on ? "#34c759" : Theme.fillStrong
	Behavior on color { ColorAnimation { duration: Theme.fast } }
	Rectangle {
		width: 18; height: 18; radius: 9; y: 2; x: sw.on ? 18 : 2; color: "#ffffff"
		Behavior on x { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
	}
	MouseArea { anchors { fill: parent; margins: -4 } onClicked: sw.toggled(!sw.on) }
}
