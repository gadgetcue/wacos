import QtQuick
import ".."

// A capsule that fills from the left.
Rectangle {
	id: bar
	property real value: 0           // 0..1
	property color tint: "#0a84ff"
	height: 6; radius: height / 2; color: Qt.rgba(1, 1, 1, 0.14)
	Rectangle {
		width: Math.max(parent.height, parent.width * Math.max(0, Math.min(1, bar.value))); height: parent.height; radius: parent.radius; color: bar.tint
		visible: bar.value > 0.004
		Behavior on width { enabled: Theme.motion; NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
	}
}
