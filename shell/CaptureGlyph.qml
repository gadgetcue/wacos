import QtQuick
import QtQuick.Shapes

// The toolbar's own line symbols (24 x 24), in the manner of the Mac's capture toolbar.
Item {
	id: g
	property string name
	property color color: "#ffffff"
	property real size: 20
	implicitWidth: size; implicitHeight: size
	readonly property var paths: ({
		close: "M7 7l10 10M17 7L7 17",
		screen: "M3 5h18v12H3zM9 20h6M12 17v3",
		window: "M3 5h18v14H3zM3 9h18M6 7h.01M8.5 7h.01",
		area: "M4 8V5h3M10 5h4M17 5h3v3M20 11v2M20 16v3h-3M14 19h-4M7 19H4v-3M4 13v-2",
		recscreen: "M3 5h18v12H3zM9 20h6M12 17v3M12 9a2 2 0 1 0 0 4a2 2 0 1 0 0-4z",
		recwindow: "M3 5h18v14H3zM3 9h18M12 12a2 2 0 1 0 0 4a2 2 0 1 0 0-4z",
		recarea: "M4 8V5h3M10 5h4M17 5h3v3M20 11v2M20 16v3h-3M14 19h-4M7 19H4v-3M4 13v-2M12 9.5a2.5 2.5 0 1 0 0 5a2.5 2.5 0 1 0 0-5z",
		caret: "M7 10l5 5 5-5",
		check: "M5 12.5l4.5 4.5L19 7"
	})
	Shape {
		anchors.fill: parent
		preferredRendererType: Shape.CurveRenderer
		ShapePath {
			strokeColor: g.color; strokeWidth: 1.6; fillColor: "transparent"
			capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
			scale: Qt.size(g.size / 24, g.size / 24)
			PathSvg { path: g.paths[g.name] || "" }
		}
	}
}
