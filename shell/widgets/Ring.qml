import QtQuick
import QtQuick.Shapes
import ".."

// A progress ring: a faint track, a round-capped arc from the top, and a word in the middle.
Item {
	id: ring
	property real value: 0          // 0..1
	property color tint: "#0a84ff"
	property real thick: width * 0.1
	property string label: ""
	property color track: Qt.alpha(tint, 0.22)
	property bool eased: true
	property real shown: value
	Behavior on shown { enabled: Theme.motion && ring.eased; NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
	Shape {
		anchors.fill: parent
		preferredRendererType: Shape.CurveRenderer
		ShapePath {
			strokeColor: ring.track; strokeWidth: ring.thick; fillColor: "transparent"
			PathAngleArc { centerX: ring.width / 2; centerY: ring.height / 2; radiusX: (ring.width - ring.thick) / 2; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
		}
		ShapePath {
			strokeColor: ring.shown > 0.002 ? ring.tint : "transparent"; strokeWidth: ring.thick; fillColor: "transparent"; capStyle: ShapePath.RoundCap
			PathAngleArc { centerX: ring.width / 2; centerY: ring.height / 2; radiusX: (ring.width - ring.thick) / 2; radiusY: radiusX; startAngle: -90; sweepAngle: 359.9 * Math.max(0, Math.min(1, ring.shown)) }
		}
	}
	T { anchors.centerIn: parent; width: parent.width; height: parent.height * 0.4; px: ring.width * 0.24; bold: true; align: 1; text: ring.label }
}
