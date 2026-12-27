import QtQuick
import QtQuick.Shapes
import "lib/Icons.js" as Icons
import "lib/Round.js" as Round

// Outline icon from the built-in set, its corners rounded as SF Symbols are.
Item {
	id: root
	property string name
	property color color: Theme.text
	property real size: 18
	property real stroke: 1.7
	property bool filled: false
	implicitWidth: size
	implicitHeight: size

	Shape {
		anchors.fill: parent
		preferredRendererType: Shape.CurveRenderer
		ShapePath {
			strokeColor: root.color
			strokeWidth: root.stroke
			fillColor: root.filled ? root.color : "transparent"
			capStyle: ShapePath.RoundCap
			joinStyle: ShapePath.RoundJoin
			scale: Qt.size(root.size / 24, root.size / 24)
			PathSvg { path: Round.path(Icons.paths[root.name]) }
		}
	}
}
