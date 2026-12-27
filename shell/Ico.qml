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
	readonly property var solid: Icons.solid[name] || null
	implicitWidth: size
	implicitHeight: size

	Shape {
		anchors.fill: parent
		preferredRendererType: Shape.CurveRenderer
		// Drawn at twice the size and scaled down, so the edges stay smooth where the graphics driver
		// gives the shape no antialiasing of its own (virtual machines).
		layer.enabled: true
		layer.smooth: true
		layer.textureSize: Qt.size(Math.ceil(width * Screen.devicePixelRatio) * 2, Math.ceil(height * Screen.devicePixelRatio) * 2)
		ShapePath {
			strokeColor: root.color
			strokeWidth: root.stroke
			fillColor: root.filled ? root.color : "transparent"
			capStyle: ShapePath.RoundCap
			joinStyle: ShapePath.RoundJoin
			scale: Qt.size(root.size / 24, root.size / 24)
			PathSvg { path: Round.path(root.solid ? (root.solid.line || "") : Icons.paths[root.name]) }
		}
		// The solid parts of the symbols that are drawn filled.
		ShapePath {
			strokeColor: root.solid && root.solid.fill ? root.color : "transparent"
			strokeWidth: 0.9
			fillColor: root.color
			joinStyle: ShapePath.RoundJoin
			scale: Qt.size(root.size / 24, root.size / 24)
			PathSvg { path: root.solid ? (root.solid.fill || "") : "" }
		}
	}
}
