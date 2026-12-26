import QtQuick
import ".."

// The slider of WacOS, after macOS 27: a thin track and a small white capsule knob. While held, the knob eases
// (150 ms) into slightly larger clear glass that shows the track thicker, and eases back on release.
// value is 0..1. moved(v) fires for every step of a drag, released() when the drag ends. Arrow keys step it.
Item {
	id: sl
	property real value: 0
	property real keyStep: 0.05
	property bool accented: false      // fill in the accent colour instead of the plain ink
	signal moved(real v)
	signal released()
	implicitWidth: 230
	implicitHeight: 28
	activeFocusOnTab: true
	opacity: enabled ? 1 : 0.43

	readonly property int pad: 11
	readonly property real k: height / 28
	readonly property real v: Math.max(0, Math.min(1, value))
	readonly property color ink: accented ? Theme.accent : (Theme.dark ? "#ffffff" : "#1c1c1e")
	readonly property color rest: Theme.dark ? "#5c5c62" : "#c8c8ce"
	property real glass: ma.pressed ? 1 : 0          // 0 at rest, 1 held
	Behavior on glass { NumberAnimation { duration: Theme.motion ? 150 : 0; easing.type: Easing.InOutQuad } }

	Rectangle {   // hover wash
		anchors.fill: parent; radius: height / 2
		visible: ma.containsMouse && sl.enabled
		color: Theme.dark ? Qt.rgba(1, 1, 1, 0.086) : Qt.rgba(0, 0, 0, 0.055)
	}
	Rectangle {
		id: track
		x: sl.pad; width: sl.width - 2 * sl.pad; height: 6 * sl.k; radius: height / 2
		anchors.verticalCenter: parent.verticalCenter
		color: sl.rest
		Rectangle { width: Math.max(height, parent.width * sl.v); height: parent.height; radius: height / 2; color: sl.ink; visible: sl.v > 0 }
	}
	Rectangle {
		visible: sl.activeFocus
		anchors { fill: knob; margins: -3 } radius: height / 2; color: "transparent"
		border { width: 2; color: Qt.alpha(Theme.accent, 0.7) }
	}
	Item {
		id: knob
		readonly property real edge: Math.min(10 * sl.k, track.width / 2)
		readonly property real cx: Math.max(track.x + edge, Math.min(track.x + track.width - edge, track.x + track.width * sl.v))
		width: (28 + 10 * sl.glass) * sl.k
		height: (18 + 6 * sl.glass) * sl.k
		x: cx - width / 2
		y: (sl.height - height) / 2
		Repeater {   // soft shadow, a little deeper under the glass
			model: 3
			Rectangle {
				required property int index
				readonly property real g: (index + 1) * sl.k / 2
				x: -g; y: -g + (0.5 + sl.glass) * sl.k; width: knob.width + 2 * g; height: knob.height + 2 * g; radius: height / 2
				color: Qt.rgba(0, 0, 0, 9 / 255)
			}
		}
		Item {
			anchors.fill: parent
			visible: sl.glass > 0.01
			opacity: Math.min(1, sl.glass * 2)
			Rectangle { anchors.fill: parent; radius: height / 2; color: Theme.dark ? Qt.rgba(0.2, 0.2, 0.22, 0.86) : Qt.rgba(0.95, 0.95, 0.96, 0.86) }
			// the track as the glass shows it: thicker inside the knob, filled up to the value
			Item {
				id: seen
				readonly property real from: Math.max(1, track.x - knob.x)
				readonly property real to: Math.min(knob.width - 1, track.x + track.width - knob.x)
				readonly property real fillTo: Math.max(from, Math.min(to, track.x + track.width * sl.v - knob.x))
				height: track.height * (1 + 0.6 * sl.glass); width: parent.width
				anchors.verticalCenter: parent.verticalCenter
				readonly property real endL: from > 1 ? height / 2 : 2 * sl.k     // round only where the track itself ends
				readonly property real endR: to < knob.width - 1 ? height / 2 : 2 * sl.k
				Rectangle { x: seen.from; width: seen.to - x; height: parent.height; color: sl.rest; topLeftRadius: seen.endL; bottomLeftRadius: seen.endL; topRightRadius: seen.endR; bottomRightRadius: seen.endR }
				Rectangle { x: seen.from; width: seen.fillTo - x; height: parent.height; color: sl.ink; visible: width > 1; topLeftRadius: seen.endL; bottomLeftRadius: seen.endL; topRightRadius: height / 2; bottomRightRadius: height / 2 }
			}
			Rectangle { anchors { fill: parent; margins: 0.5 } radius: height / 2; color: "transparent"; border { width: 1; color: Theme.dark ? Qt.rgba(1, 1, 1, 0.42) : Qt.rgba(1, 1, 1, 0.9) } }
			Rectangle { anchors.fill: parent; radius: height / 2; color: "transparent"; border { width: sl.k; color: Qt.rgba(0, 0, 0, 55 / 255 * sl.glass) } }
		}
		Rectangle { anchors.fill: parent; radius: height / 2; color: "#ffffff"; opacity: 1 - sl.glass; visible: opacity > 0.01 }
	}
	MouseArea {
		id: ma
		anchors.fill: parent
		hoverEnabled: true
		cursorShape: Qt.PointingHandCursor
		function set(e) { sl.moved(Math.max(0, Math.min(1, (e.x - sl.pad) / Math.max(1, width - 2 * sl.pad)))) }
		onPressed: e => { set(e) }
		onPositionChanged: e => { if (pressed) set(e) }
		onReleased: sl.released()
	}
	Keys.onLeftPressed: { sl.moved(Math.max(0, sl.v - sl.keyStep)); sl.released() }
	Keys.onRightPressed: { sl.moved(Math.min(1, sl.v + sl.keyStep)); sl.released() }
}
