import QtQuick

// Slider: a thin track with a round knob that grows a little while held.
Item {
	id: root
	property real from: 0
	property real to: 1
	property real value: 0
	property real neutral: from     // the fill starts here (the middle for a two-sided slider)
	signal moved(real value)      // the owner changes what "value" is bound to; writing it here would cut that binding
	implicitWidth: 160; implicitHeight: 22
	readonly property real pos: (value - from) / (to - from)
	readonly property real zero: (neutral - from) / (to - from)
	Rectangle { id: track; anchors.verticalCenter: parent.verticalCenter; x: 8; width: parent.width - 16; height: 4; radius: 2; color: Theme.fillStrong
		Rectangle { x: Math.min(root.pos, root.zero) * parent.width; width: Math.abs(root.pos - root.zero) * parent.width; height: 4; radius: 2; color: Theme.accent }
	}
	Rectangle {
		x: 8 + root.pos * track.width - width / 2; anchors.verticalCenter: parent.verticalCenter
		width: ma.pressed ? 20 : 16; height: width; radius: width / 2; color: "#ffffff"
		border { width: 0.5; color: Qt.rgba(0, 0, 0, 0.2) }
		Behavior on width { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
	}
	MouseArea {
		id: ma
		anchors.fill: parent
		function at(x) { const v = root.from + Math.max(0, Math.min(1, (x - 8) / track.width)) * (root.to - root.from); root.moved(v) }
		onPressed: e => at(e.x)
		onPositionChanged: e => { if (pressed) at(e.x) }
		onDoubleClicked: root.moved(root.neutral)
	}
}
