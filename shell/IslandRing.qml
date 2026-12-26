import QtQuick
import QtQuick.Shapes

// A progress ring: a faint full circle and a bright arc from the top, clockwise.
Item {
	id: ring
	property real value: 0                    // 0..1
	property color color: "#ffffff"
	property real line: 3
	property real size: 18
	implicitWidth: size; implicitHeight: size
	Shape {
		anchors.fill: parent
		preferredRendererType: Shape.CurveRenderer
		ShapePath {
			strokeColor: Qt.alpha(ring.color, 0.22); strokeWidth: ring.line; fillColor: "transparent"
			PathAngleArc { centerX: ring.size / 2; centerY: ring.size / 2; radiusX: (ring.size - ring.line) / 2; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
		}
		ShapePath {
			strokeColor: ring.color; strokeWidth: ring.line; fillColor: "transparent"; capStyle: ShapePath.RoundCap
			PathAngleArc { centerX: ring.size / 2; centerY: ring.size / 2; radiusX: (ring.size - ring.line) / 2; radiusY: radiusX; startAngle: -90; sweepAngle: 360 * Math.max(0.001, Math.min(1, ring.value)) }
		}
	}
}
