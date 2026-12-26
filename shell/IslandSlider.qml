import QtQuick

// A level bar you can drag: a faint track, a white fill and an icon at its left.
Item {
	id: s
	property real value: 0
	property string icon: ""
	signal moved(real v)
	implicitHeight: 30
	Rectangle {
		anchors.fill: parent; radius: height / 2; color: Qt.rgba(1, 1, 1, 0.14); clip: true
		Rectangle { width: Math.max(parent.height, parent.width * Math.max(0, Math.min(1, s.value))); height: parent.height; radius: height / 2; color: "#ffffff"
			Behavior on width { enabled: !area.pressed && Theme.motion; NumberAnimation { duration: Theme.fast } } }
		Ico { x: 8; anchors.verticalCenter: parent.verticalCenter; name: s.icon; size: 15; color: "#1c1c1f" }
	}
	MouseArea {
		id: area
		anchors.fill: parent
		function at(x) { s.moved(Math.max(0, Math.min(1, x / width))) }
		onPressed: e => at(e.x)
		onPositionChanged: e => { if (pressed) at(e.x) }
		onWheel: w => s.moved(Math.max(0, Math.min(1, s.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
	}
}
